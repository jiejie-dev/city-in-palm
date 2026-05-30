# 09 - 美术风格指南

## 整体风格定义

### 风格关键词
- **写实风格**: 基于真实世界的视觉表现
- **精致细节**: 建筑和环境的精细刻画
- **自然色彩**: 接近真实世界的色彩搭配
- **现代感**: 符合现代审美趋势

### 参考游戏
- Cities: Skylines (城市天际线)
- SimCity (模拟城市)
- Anno 1800
- Transport Fever 2

---

## 建筑设计规范

### 建筑风格分类

#### 住宅建筑
- **风格**: 现代简约风格
- **特点**: 简洁的几何形状，大面积玻璃窗
- **色彩**: 白色、灰色、米色为主
- **细节**: 阳台、窗户、屋顶花园

#### 商业建筑
- **风格**: 现代商业风格
- **特点**: 高大的玻璃幕墙，醒目的店招
- **色彩**: 蓝色、银色、金色
- **细节**: 广告牌、霓虹灯、入口设计

#### 工业建筑
- **风格**: 工业实用风格
- **特点**: 厂房结构，烟囱，管道
- **色彩**: 灰色、铁锈色、深蓝
- **细节**: 机械设备，储料罐，传送带

#### 公共服务建筑
- **风格**: 现代公共建筑风格
- **特点**: 开放空间，绿化景观
- **色彩**: 白色、绿色、原木色
- **细节**: 广场、雕塑、绿化

### 建筑尺寸规范

```csharp
public class BuildingArtSpec
{
    // 1×1 建筑 (10m × 10m)
    public static readonly Vector3 SmallSize = new Vector3(10, 10, 10);

    // 2×2 建筑 (20m × 20m)
    public static readonly Vector3 MediumSize = new Vector3(20, 20, 20);

    // 3×3 建筑 (30m × 30m)
    public static readonly Vector3 LargeSize = new Vector3(30, 30, 30);

    // 4×4 建筑 (40m × 40m)
    public static readonly Vector3 HugeSize = new Vector3(40, 40, 40);
}
```

### 建筑多边形预算

| 建筑类型 | LOD0 (近景) | LOD1 (中景) | LOD2 (远景) |
|---------|-------------|-------------|-------------|
| 小型建筑 | 5,000-10,000 | 2,000-5,000 | 500-1,000 |
| 中型建筑 | 10,000-20,000 | 5,000-10,000 | 1,000-2,000 |
| 大型建筑 | 20,000-40,000 | 10,000-20,000 | 2,000-4,000 |
| 特殊建筑 | 40,000-80,000 | 20,000-40,000 | 4,000-8,000 |

---

## 地形设计规范

### 地形类型

#### 平原
- **颜色**: 浅绿色草地，深褐色土地
- **纹理**: 草地纹理，土地纹理
- **细节**: 小草，野花，小石子

#### 森林
- **颜色**: 深绿色树冠，褐色树干
- **模型**: 多种树木混合
- **密度**: 根据森林密度调整

#### 山地
- **颜色**: 灰色岩石，褐色土壤
- **纹理**: 岩石纹理，土壤纹理
- **高度**: 0-100米高度变化

#### 水域
- **颜色**: 蓝绿色，透明度变化
- **效果**: 水面反射，波纹动画
- **深度**: 浅水区和深水区

### 地形材质

```csharp
public class TerrainMaterial
{
    // 基础地形材质
    public Material GrassMaterial;    // 草地
    public Material DirtMaterial;     // 泥土
    public Material RockMaterial;     // 岩石
    public Material SandMaterial;     // 沙地
    public Material WaterMaterial;    // 水面

    // 混合材质
    public MaterialTransition GrassToDirt;
    public MaterialTransition GrassToRock;
    public MaterialTransition DirtToRock;
}
```

---

## 角色设计规范

### 市民设计

- **风格**: 简约写实风格
- **比例**: 7-8头身比例
- **服装**: 现代休闲服装
- **颜色**: 中性色调，避免过于鲜艳

### 角色类型

```csharp
public enum CitizenType
{
    Worker,      // 工人
    Resident,    // 居民
    Merchant,    // 商人
    Official,    // 官员
    Tourist      // 游客
}
```

### 角色动画

| 动画类型 | 描述 | 时长 |
|---------|------|------|
| Idle | 站立待机 | 循环 |
| Walk | 行走 | 循环 |
| Work | 工作 | 2-3秒 |
| Celebrate | 庆祝 | 1-2秒 |
| Idle_Sit | 坐下休息 | 循环 |

---

## UI视觉规范

### 色彩系统

```csharp
public class UIColorPalette
{
    // 主色调
    public Color PrimaryBlue = new Color(0.2f, 0.5f, 0.8f);      // #3380CC
    public Color PrimaryGreen = new Color(0.3f, 0.7f, 0.4f);     // #4DB366
    public Color PrimaryGold = new Color(0.9f, 0.75f, 0.2f);     // #E6BF33

    // 辅助色
    public Color SecondaryRed = new Color(0.9f, 0.3f, 0.3f);     // #E64D4D
    public Color SecondaryOrange = new Color(0.95f, 0.6f, 0.2f); // #F29933
    public Color SecondaryPurple = new Color(0.6f, 0.3f, 0.8f);  // #994DCC

    // 中性色
    public Color NeutralWhite = new Color(0.95f, 0.95f, 0.95f);  // #F2F2F2
    public Color NeutralGray = new Color(0.6f, 0.6f, 0.6f);      // #999999
    public Color NeutralDark = new Color(0.2f, 0.2f, 0.2f);      // #333333

    // 背景色
    public Color BackgroundLight = new Color(0.95f, 0.95f, 0.95f, 0.9f);
    public Color BackgroundDark = new Color(0.15f, 0.15f, 0.15f, 0.95f);
}
```

### 字体规范

```csharp
public class UIFontSpec
{
    // 标题字体
    public Font TitleFont;        // 衬线字体，用于标题
    public int TitleLarge = 36;   // 大标题
    public int TitleMedium = 28;  // 中标题
    public int TitleSmall = 22;   // 小标题

    // 正文字体
    public Font BodyFont;         // 无衬线字体，用于正文
    public int BodyLarge = 18;    // 大正文
    public int BodyMedium = 16;   // 中正文
    public int BodySmall = 14;    // 小正文

    // 数字字体
    public Font NumberFont;       // 等宽字体，用于数字
}
```

### 按钮样式

```csharp
public class UIButtonStyle
{
    // 主要按钮
    public Color PrimaryNormal = new Color(0.2f, 0.5f, 0.8f);
    public Color PrimaryHover = new Color(0.3f, 0.6f, 0.9f);
    public Color PrimaryPressed = new Color(0.1f, 0.4f, 0.7f);
    public Color PrimaryDisabled = new Color(0.5f, 0.5f, 0.5f);

    // 次要按钮
    public Color SecondaryNormal = new Color(0.9f, 0.75f, 0.2f);
    public Color SecondaryHover = new Color(0.95f, 0.8f, 0.3f);
    public Color SecondaryPressed = new Color(0.85f, 0.7f, 0.15f);

    // 危险按钮
    public Color DangerNormal = new Color(0.9f, 0.3f, 0.3f);
    public Color DangerHover = new Color(0.95f, 0.4f, 0.4f);
    public Color DangerPressed = new Color(0.85f, 0.2f, 0.2f);

    // 圆角
    public float CornerRadius = 8f;

    // 阴影
    public Color ShadowColor = new Color(0, 0, 0, 0.3f);
    public Vector2 ShadowOffset = new Vector2(2, -2);
}
```

---

## 特效设计

### 建筑特效

```csharp
public class BuildingEffects
{
    // 建造动画
    public ParticleSystem BuildParticles;     // 建造粒子
    public AnimationCurve BuildScaleCurve;    // 建造缩放曲线

    // 升级特效
    public ParticleSystem UpgradeParticles;   // 升级粒子
    public Material UpgradeGlowMaterial;      // 升级发光材质

    // 生产特效
    public ParticleSystem SmokeParticles;     // 烟囱烟雾
    public ParticleSystem SparkParticles;     // 火花特效

    // 拆除特效
    public ParticleSystem DemolishParticles;  // 拆除灰尘
    public Animation DemolishAnimation;       // 拆除动画
}
```

### 环境特效

```csharp
public class EnvironmentEffects
{
    // 天气效果
    public ParticleSystem RainParticles;
    public ParticleSystem SnowParticles;
    public ParticleSystem FogEffect;

    // 时间效果
    public Light SunLight;
    public Material SkyboxMaterial;
    public Gradient DayNightGradient;

    // 季节效果
    public Material SpringGrass;
    public Material SummerGrass;
    public Material AutumnGrass;
    public Material WinterGrass;
}
```

### UI特效

```csharp
public class UIEffects
{
    // 资源变化特效
    public GameObject ResourceGainEffect;     // 资源增加
    public GameObject ResourceLossEffect;     // 资源减少

    // 成就特效
    public GameObject AchievementEffect;      // 成就达成
    public GameObject LevelUpEffect;          // 升级特效

    // 交易特效
    public GameObject TradeCompleteEffect;    // 交易完成
    public GameObject CoinEffect;             // 金币特效
}
```

---

## 光照与渲染

### 光照设置

```csharp
public class LightingSettings
{
    // 主光源（太阳）
    public Light SunLight;
    public Color SunColor = new Color(1f, 0.95f, 0.8f);
    public float SunIntensity = 1.2f;
    public Vector3 SunRotation = new Vector3(50, -30, 0);

    // 环境光
    public Color AmbientColor = new Color(0.4f, 0.45f, 0.5f);
    public float AmbientIntensity = 0.6f;

    // 反射探针
    public ReflectionProbe GlobalProbe;
    public ReflectionProbe[] LocalProbes;

    // 后处理
    public PostProcessVolume PostProcess;
}
```

### 渲染管线设置

```csharp
public class RenderPipelineSettings
{
    // 使用URP（Universal Render Pipeline）
    public UniversalRenderPipelineAsset URPAsset;

    // 阴影设置
    public ShadowResolution ShadowResolution = ShadowResolution._2048;
    public float ShadowDistance = 200f;
    public int ShadowCascadeCount = 4;

    // 抗锯齿
    public AntialiasingMode Antialiasing = AntialiasingMode.MSAA;
    public int MSAASampleCount = 4;

    // 后处理
    public bool EnableBloom = true;
    public bool EnableAmbientOcclusion = true;
    public bool EnableColorGrading = true;
}
```

---

## 音频设计

### 音乐

```csharp
public class MusicManager : Singleton<MusicManager>
{
    public AudioClip MainMenuTheme;
    public AudioClip GameplayTheme;
    public AudioClip NightTheme;
    public AudioClip CelebrationTheme;

    public void PlayTheme(GameState state)
    {
        switch (state)
        {
            case GameState.MainMenu:
                PlayMusic(MainMenuTheme);
                break;
            case GameState.Playing:
                PlayMusic(GameplayTheme);
                break;
        }
    }
}
```

### 音效

```csharp
public class SoundEffects
{
    // 建筑音效
    public AudioClip BuildSound;
    public AudioClip UpgradeSound;
    public AudioClip DemolishSound;

    // UI音效
    public AudioClip ButtonClick;
    public AudioClip ButtonHover;
    public AudioClip MenuOpen;
    public AudioClip MenuClose;

    // 环境音效
    public AudioClip[] AmbientSounds;
    public AudioClip TrafficSound;
    public AudioClip NatureSound;

    // 资源音效
    public AudioClip CollectSound;
    public AudioClip TradeSound;
    public AudioClip CoinSound;
}
```

---

## 资产制作流程

### 建筑制作流程

```
概念设计 → 3D建模 → UV展开 → 材质制作 → 灯光烘焙 → LOD制作 → 导入Unity
```

### 资产命名规范

```
[类型]_[名称]_[变体]_[LOD级别]

示例:
bld_residential_house_01_lod0.fbx
bld_commercial_shop_02_lod1.fbx
bld_industrial_factory_03_lod2.fbx
env_tree_pine_01.fbx
env_rock_large_01.fbx
```

### 材质命名规范

```
[类型]_[名称]_[属性]

示例:
mat_bld_house_wall
mat_bld_house_roof
mat_env_grass
mat_env_rock
mat_ui_button_primary
```

---

## 性能优化建议

### 纹理优化

| 资产类型 | 建议分辨率 | 格式 |
|---------|-----------|------|
| 建筑贴图 | 1024×1024 | DXT5/BC7 |
| 地形贴图 | 512×512 | DXT1/BC1 |
| UI图标 | 256×256 | RGBA32 |
| 特效贴图 | 256×256 | RGBA32 |

### 模型优化

- 使用合理的多边形数量
- 制作3级LOD
- 合并相同材质的网格
- 使用GPU Instancing

### 渲染优化

- 使用遮挡剔除
- 合理设置阴影距离
- 使用光照探针
- 控制实时光源数量
