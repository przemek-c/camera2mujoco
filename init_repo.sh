#!/usr/bin/env bash
set -e

PROJECT_NAME="video2mujoco-bimanual"

echo "Initializing $PROJECT_NAME repository structure..."

mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"

# Create directory structure
mkdir -p configs
mkdir -p assets/robots/unitree_g1_arms
mkdir -p assets/robots/shadow_hand_e3m5
mkdir -p assets/objects
mkdir -p assets/scenes
mkdir -p src/s01_ingest
mkdir -p src/s02_perception
mkdir -p src/s03_retargeting
mkdir -p src/s04_sim_builder
mkdir -p src/s05_physics_opt
mkdir -p src/s06_data_export
mkdir -p scripts
mkdir -p workspace

# Add __init__.py files so src modules are importable
touch src/__init__.py
touch src/s01_ingest/__init__.py
touch src/s02_perception/__init__.py
touch src/s03_retargeting/__init__.py
touch src/s04_sim_builder/__init__.py
touch src/s05_physics_opt/__init__.py
touch src/s06_data_export/__init__.py

# Keep empty directories tracked in Git
touch workspace/.gitkeep
touch assets/robots/unitree_g1_arms/.gitkeep
touch assets/robots/shadow_hand_e3m5/.gitkeep
touch assets/scenes/.gitkeep

# Create .gitignore
cat << 'EOF' > .gitignore
# Python & Virtual Environments
.venv/
venv/
__pycache__/
*.py[cod]
*$py.class
*.egg-info/
dist/
build/

# Video & Simulation Workspaces (large intermediate artifacts)
workspace/*
!workspace/.gitkeep

# IDE & OS
.vscode/
.idea/
.DS_Store
EOF

# Create pyproject.toml
cat << 'EOF' > pyproject.toml
[project]
name = "video2mujoco-bimanual"
version = "0.1.0"
description = "Convert bimanual manipulation videos into MuJoCo training datasets for Unitree G1 + Shadow E3M5."
readme = "README.md"
requires-python = ">=3.10"
dependencies = [
    "mujoco>=3.1.0",
    "numpy>=1.26.0",
    "opencv-python>=4.9.0",
    "pyyaml>=6.0",
]

[project.optional-dependencies]
retargeting = [
    "mink",
    "dex-retargeting",
]

[tool.setuptools.packages.find]
where = ["."]
include = ["src*"]
EOF

# Create README.md
cat << 'EOF' > README.md
# Video2MuJoCo Bimanual

Pipeline for converting bimanual human manipulation videos into physics-verified MuJoCo trajectories for **Unitree G1 arms** paired with **Shadow Hand E3M5** end-effectors.

See [ROADMAP.md](ROADMAP.md) for the 10-point development plan.
EOF

# Create ROADMAP.md
cat << 'EOF' > ROADMAP.md
# Video-to-MuJoCo Bimanual Pipeline Roadmap

**Target Embodiment:** Dual Unitree G1 Arms + Left/Right Shadow Hand E3M5  
**Task Domain:** Bimanual tabletop manipulation (e.g., grasping, lifting, and pouring cups)

---

## Phase 1: Simulation Foundation (Start Here)
- [ ] **Point 7: Build & Automate the Simplified MuJoCo Scene (MJCF)**
  - Download `unitree_g1` and `shadow_hand` (E3M5) from `mujoco_menagerie`.
  - Weld left and right Shadow E3M5 hands onto the Unitree G1 wrist links (freezing the G1 pelvis/legs to a fixed stand for fast tabletop computation).
  - Create `cup.xml` using primitive MuJoCo geoms (`cylinder`/`capsule` ring) for stable, fast contact physics.
  - Write `src.s04_sim_builder` to programmatically inject object coordinates `(x, y, z)` into `tabletop_sandbox.xml`.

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
EOF

# Create configs placeholders
cat << 'EOF' > configs/robot_g1_shadow.yaml
robot:
  name: "unitree_g1_dual_shadow_e3m5"
  mjcf_path: "assets/robots/g1_dual_shadow.xml"
  base_height: 0.75
EOF

cat << 'EOF' > configs/camera_default.yaml
camera:
  target_fps: 30
  aruco_dict: "DICT_4X4_50"
  aruco_marker_size_m: 0.05
EOF

# Create primitive cup.xml
cat << 'EOF' > assets/objects/cup.xml
<mujoco model="primitive_cup">
  <worldbody>
    <body name="cup" pos="0.35 0.0 0.80">
      <freejoint name="cup_joint"/>
      <geom type="cylinder" size="0.038 0.004" pos="0 0 0.004" rgba="0.2 0.6 0.9 1" mass="0.05"/>
      <geom type="capsule" fromto="0.036 0 0.006 0.040 0 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="0.025 0.025 0.006 0.028 0.028 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="0 0.036 0.006 0 0.040 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="-0.025 0.025 0.006 -0.028 0.028 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="-0.036 0 0.006 -0.040 0 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="-0.025 -0.025 0.006 -0.028 -0.028 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="0 -0.036 0.006 0 -0.040 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
      <geom type="capsule" fromto="0.025 -0.025 0.006 0.028 -0.028 0.095" size="0.004" rgba="0.2 0.6 0.9 1" mass="0.01"/>
    </body>
  </worldbody>
</mujoco>
EOF

# Create starter scripts
touch scripts/run_sandbox.py
touch src/s04_sim_builder/build_robot.py

# Initialize Git repository
git init -q
git add .
git commit -m "chore: initialize project structure and 10-point roadmap" -q

echo "Done! Repository created at ./$PROJECT_NAME"
