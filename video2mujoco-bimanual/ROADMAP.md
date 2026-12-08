# Video-to-MuJoCo Bimanual Pipeline Roadmap

**Target Embodiment:** Dual Unitree G1 Arms + Left/Right Shadow Hand E3M5  
**Task Domain:** Bimanual tabletop manipulation (e.g., grasping, lifting, and pouring cups)

---

## Phase 1: Simulation Foundation (Start Here)

- [ ] **Point 7: Build & Automate the Simplified MuJoCo Scene (MJCF)**

  ### 1.1 Acquire Base Robot Assets (`mujoco_menagerie`)
  - Download `unitree_g1` into `assets/robots/unitree_g1_arms/` and `shadow_hand` (E3M5 left/right variants) into `assets/robots/shadow_hand_e3m5/`.
  - Retain all STL/OBJ collision and visual meshes and verify `<compiler meshdir="..." texturedir="..."/>` relative paths resolve cleanly from `assets/robots/`.
  - Keep a clear separation between visual meshes (`contype="0" conaffinity="0"`) and simplified collision primitives/convex hulls on robot links and finger phalanges for fast contact solving.

  ### 1.2 Assemble Dual-Arm + Dual-Hand Embodiment (`assets/robots/g1_dual_shadow.xml`)
  - **Fixed Upper-Body Base:** Strip or weld the Unitree G1 pelvis/legs to a static pedestal at `base_height: 0.75` m (matching `configs/robot_g1_shadow.yaml`) so inverse kinematics and physics spend zero compute on bipedal balancing.
  - **Wrist Integration:** Attach the left and right Shadow Hand E3M5 models onto the G1 left/right wrist links (`<body name="lh_forearm">` / `<body name="rh_forearm">` or wrist palm mounts) with calibrated `pos` and `quat` offsets so palms face forward/inward in a natural tabletop reach pose.
  - **Namespace Isolation:** Prefix all Shadow Hand bodies, joints, tendons, equality constraints, sensors, and actuators (`lh_*` and `rh_*`) to prevent MJCF name collisions between the two hands.
  - **Contact Filtering:** Add `<contact><exclude .../></contact>` pairs between each G1 wrist link and its attached Shadow palm/forearm base to eliminate false self-collision forces.
  - **Neutral Ready Keyframe:** Define a `<keyframe><key name="home" qpos="..." ctrl="..."/></keyframe>` placing both arms in a comfortable pre-grasp tabletop posture (elbows bent forward, hands open above the workspace).

  ### 1.3 Tabletop Environment & Primitive Objects (`assets/objects/cup.xml`, `assets/scenes/tabletop_sandbox.xml`)
  - **Tabletop Geometry:** Add a static table body in front of the robot (surface centered around `x = 0.35 m, y = 0.0 m`, top surface height aligned with `cup.xml` at `z = 0.80 m`) with high-stability contact parameters (`condim="4"` for torsional friction during cylinder grasps).
  - **ArUco World Origin:** Add a `<site name="table_origin"/>` representing the real-world ArUco marker coordinate frame so Phase 2/3 camera poses map 1:1 into MuJoCo coordinates.
  - **Primitive Cup Verification:** Use `assets/objects/cup.xml` (`freejoint="cup_joint"`, 0.05 kg cylinder base + 8 × 0.01 kg capsule wall ring, ~9.5 cm tall, ~3.8 cm radius) rather than triangle meshes to avoid thin-wall tunneling during bimanual grasps.
  - **Virtual Cameras:** Add calibrated `<camera>` tags (front/angled overview + optional wrist views) configured for 30 FPS rendering to match `configs/camera_default.yaml`.

  ### 1.4 Programmatic Scene Builder (`src/s04_sim_builder/build_robot.py`)
  - Use `mujoco.MjSpec` (MuJoCo ≥ 3.1) or XML composition to load `configs/robot_g1_shadow.yaml`, attach `assets/robots/g1_dual_shadow.xml`, include `assets/objects/cup.xml`, and emit `assets/scenes/tabletop_sandbox.xml` (or task-specific `workspace/<task_id>/env.xml`).
  - Expose a clean Python API, e.g. `build_scene(cup_pos=(0.35, 0.0, 0.80), cup_quat=(1, 0, 0, 0), output_path=...)`, so downstream perception stages can inject measured object poses programmatically.
  - Validate the generated MJCF by compiling with `mujoco.MjModel.from_xml_path(...)` and asserting expected joint/actuator counts and zero compilation warnings.

  ### 1.5 Sandbox Verification & Phase 1 Exit Criteria (`scripts/run_sandbox.py`)
  - Step the simulation for 5–10 seconds (`dt = 0.002`, `mj_step`) from the `home` keyframe and verify:
    - [ ] `g1_dual_shadow.xml` and `tabletop_sandbox.xml` load with zero MuJoCo XML/mesh errors.
    - [ ] The cup rests stably on the table (`|Δz| < 1 mm`, zero drift/jitter, zero `NaN` accelerations).
    - [ ] Left/right G1 arm joints and `lh_*`/`rh_*` Shadow actuators respond smoothly to test sinusoidal/target commands in `mujoco.viewer`.
    - [ ] Both hands can reach the target cup zone `(x ≈ 0.35, y ∈ [-0.25, 0.25], z ≈ 0.80..0.95)` without workspace singularities or self-collision locks.

---

## Phase 2: Architecture & Video Ingestion
- [ ] **Point 1: Define Scope and Target Hardware**
  - Lock camera setup to a fixed front/angled tabletop view with an ArUco reference marker on the table surface.
- [ ] **Point 2: Design Modular Pipeline Architecture**
  - Implement standardized stage-gated I/O in `workspace/<task_id>/` (`frames/`, `scene.json`, `motion.npz`, `env.xml`, `dataset.hdf5`).
- [ ] **Point 3: Set Up Video Ingestion & Preprocessing (OpenCV)**
  - Build `src.s01_ingest` using `cv2` to resample videos to 30 FPS, undistort frames, detect the table coordinate origin via `cv2.aruco`, and trim idle start/end frames.

## Phase 3: Vision & Motion Retargeting
- [ ] **Point 4: Extract 3D Scene Geometry & Object Tracking**
  - Detect the cup in frame 0 and estimate its initial 6D pose relative to the ArUco table origin, then track its 3D trajectory across frames.
- [ ] **Point 5: Estimate Bimanual Human Motion**
  - Extract 3D wrist poses and 21-keypoint hand skeletons for both hands using MediaPipe Hands (fast baseline) or HaMeR (high-accuracy 3D mesh recovery).
- [ ] **Point 6: Retarget Motion to Dual G1 Arms & Shadow Hands**
  - Use **Mink** (MuJoCo differential IK) to solve G1 arm joint angles for the left and right wrist targets.
  - Use **dex-retargeting** to map human finger keypoints to the Shadow E3M5 hand actuators.

## Phase 4: Physics Refinement, Data Export & UI
- [ ] **Point 8: Run Physics Refinement & Trajectory Optimization**
  - Stabilize raw retargeted trajectories in MuJoCo so the Shadow fingers cleanly grasp and lift the cup without mesh penetration or drops.
- [ ] **Point 9: Build the Data Collection & Export Engine**
  - Wrap `tabletop_sandbox.xml` in a Gymnasium environment and export synchronized states, actions, and camera views to **LeRobot** or **HDF5** format.
- [ ] **Point 10: Create a Simple CLI & Visual Inspector**
  - Build a unified CLI (`python -m src.cli --video input.mp4`) with MuJoCo's interactive viewer to inspect and approve trajectories before saving.
