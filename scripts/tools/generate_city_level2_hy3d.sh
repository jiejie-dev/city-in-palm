#!/usr/bin/env bash
# Batch-generate Hy3D models for buildings unlockable at city level 2 (missing only).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MAIN="$ROOT/.agents/skills/hy-3d-generation/scripts/main.py"
LOG_DIR="$ROOT/assets/models/generated/hy3d/_batch_city_level2"
mkdir -p "$LOG_DIR"

STYLE="方寸天地统一写实城市建造游戏资产，城市天际线与模拟城市风格，中性日光照明，清晰建筑体量轮廓，自然真实色彩，米白灰褐暖色基调，适度细节不夸张装饰，写实PBR材质，"
TECH="，适合上帝视角俯视城市经营游戏，独立建筑模型，无独立底座地台，主体直接落地，底面平整，主体占地块内70%至80%宽度且居中，完整UV贴图，无人物无车辆无动物无围栏无外围树木"
LOW_DENSITY="，禁止两层及以上楼层，禁止玻璃幕墙与豪华别墅造型"
INDUSTRIAL="，工业设施感明确，可见料堆或作业面，高度偏低"

run_one() {
  local asset="$1"
  local face_count="$2"
  local prompt="$3"
  local log="$LOG_DIR/${asset}.json"
  echo "=== Generating ${asset} ($(date -Iseconds)) ==="
  if python3 "$MAIN" \
    --prompt "$prompt" \
    --asset-name "$asset" \
    --model 3.1 \
    --enable-pbr \
    --face-count "$face_count" \
    | tee "$log"; then
    echo "=== OK ${asset} ==="
  else
    echo "=== FAIL ${asset} (see $log) ===" >&2
    return 1
  fi
}

run_one "stone_cottage" 175000 \
  "${STYLE}村落石砌小屋，单层低矮住宅，粗糙石块外墙灰泥勾缝，旧茅草或陶瓦坡屋顶，一扇小木门和两个小方窗，土木结构简陋，檐口约4米，早期定居点风格，10米见方地块${TECH}${LOW_DENSITY}"

run_one "wooden_cottage" 175000 \
  "${STYLE}木质小屋，单层住宅，原木或竖条木板外墙，深褐木瓦双坡屋顶，木门与两扇木框小窗，简易木柱门廊，结构规整朴素，檐口约4.5米，10米见方地块${TECH}${LOW_DENSITY}"

run_one "coal_mine" 240000 \
  "${STYLE}煤矿场，煤矿井口或露天煤坑，黑色煤堆，输送带，工业厂房与矿车轨道暗示，20米见方地块${TECH}${INDUSTRIAL}"

run_one "park" 175000 \
  "${STYLE}城市小公园，草坪与乔木，木质长椅与步道，花坛，社区绿地，10米见方地块${TECH}"

run_one "water_well" 175000 \
  "${STYLE}水井，井口与小型泵房，砖砌或混凝土井台，乡村取水设施，10米见方地块${TECH}"

echo "=== Batch complete ($(date -Iseconds)) ==="
