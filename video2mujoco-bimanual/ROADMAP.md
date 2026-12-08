# Video-to-MuJoCo Bimanual Pipeline Roadmap

**Target Embodiment:** Dual Unitree G1 Arms + Left/Right Shadow Hand E3M5  
**Task Domain:** Bimanual tabletop manipulation (e.g., grasping, lifting, and pouring cups)

---

## Phase 1: Simulation Foundation (Start Here)
- [ ] **Point 7: Build & Automate the Simplified MuJoCo Scene (MJCF)**
  - Download `unitree_g1` and `shadow_hand` (E3M5) from `mujoco_menagerie`.
  - Weld left and right Shadow E3M5 hands onto the Unitree G1 wrist links (freezing the G1 pelvis/legs to a fixed stand for fast tabletop computation).
  - Create `cup.xml` using primitive MuJoCo geoms (`cylinder`/`capsule` ring) for stable, fast contact physics.
  - Write `04_sim_builder` to programmatically inject object coordinates `(x, y, z)` into `tabletop_sandbox.xml`.

## Phase 2: Architecture & Video Ingestion
- [ ] **Point 1: Define Scope and Target Hardware**
  - Lock camera setup to a fixed front/angled tabletop view with an ArUco reference marker on the table surface.
- [ ] **Point 2: Design Modular Pipeline Architecture**
  - Implement standardized stage-gated I/O in `workspace/<task_id>/` (`frames/`, `scene.json`, `motion.npz`, `env.xml`, `dataset.hdf5`).
- [ ] **Point 3: Set Up Video Ingestion & Preprocessing (OpenCV)**
  - Build `01_ingest` using `cv2` to resample videos to 30 FPS, undistort frames, detect the table coordinate origin via `cv2.aruco`, and trim idle start/end frames.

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
