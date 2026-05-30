# 07 - UI/UX 设计

## 设计原则

### 核心原则

1. **直观易用**: 新手玩家能快速上手
2. **信息清晰**: 重要信息一目了然
3. **操作高效**: 减少重复操作步骤
4. **跨平台一致**: 保持各平台体验一致
5. **美观写实**: 符合3D写实风格

### 设计风格

- **色彩方案**: 以自然色为主，城市建造用暖色调，工业用冷色调
- **字体**: 主标题用衬线字体，正文用无衬线字体
- **图标**: 写实风格图标，清晰表意
- **动画**: 流畅的过渡动画，增强反馈感

---

## 主界面布局

### PC端布局

```
┌─────────────────────────────────────────────────────────────┐
│  [菜单]  方寸天地    [等级] [金币] [钻石]    [设置] [通知] │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│                         3D 游戏视图                         │
│                                                             │
│                                                             │
├─────────────┬───────────────────────────────────────────────┤
│  建筑列表   │              操作面板                         │
│  ┌───────┐  │  [建造] [升级] [拆除] [移动]                 │
│  │ 住宅  │  │                                               │
│  │ 商业  │  │  选中建筑信息                                 │
│  │ 工业  │  │  ┌─────────────────────────────────────┐     │
│  │ 服务  │  │  │ 名称: 伐木场                         │     │
│  │ 基础  │  │  │ 等级: Lv.3                           │     │
│  │ 特殊  │  │  │ 效率: 85%                            │     │
│  └───────┘  │  │ 工人: 3/4                            │     │
│             │  │ 产出: 木材 ×15/小时                   │     │
│             │  └─────────────────────────────────────┘     │
├─────────────┴───────────────────────────────────────────────┤
│  [任务] [交易] [市场] [联盟] [成就] [科技]                 │
└─────────────────────────────────────────────────────────────┘
```

### 移动端布局

```
┌─────────────────────┐
│ [≡] 方寸天地 [通知] │
├─────────────────────┤
│                     │
│   3D 游戏视图       │
│                     │
│                     │
├─────────────────────┤
│ 资源栏              │
│ 🪙 12,500  💎 50   │
├─────────────────────┤
│                     │
│  [建造] [交易] [任务]│
│  [市场] [联盟] [更多]│
└─────────────────────┘
```

---

## 建造模式UI

### 建造流程

```
点击建造按钮 → 选择建筑类型 → 选择具体建筑 → 放置到地图 → 确认建造
```

### 建筑选择界面

```
┌─────────────────────────────────────────┐
│  建造模式                    [关闭] [X] │
├─────────────────────────────────────────┤
│  分类: [住宅] [商业] [工业] [服务] [基础]│
├─────────────────────────────────────────┤
│                                         │
│  ┌──────┐  ┌──────┐  ┌──────┐          │
│  │ 🏠   │  │ 🏠   │  │ 🏠   │          │
│  │木屋  │  │石屋  │  │公寓  │          │
│  │成本: │  │成本: │  │成本: │          │
│  │20木  │  │30石  │  │100石 │          │
│  └──────┘  └──────┘  └──────┘          │
│                                         │
│  ┌──────┐  ┌──────┐  ┌──────┐          │
│  │ 🏠   │  │ 🏠   │  │ 🔒   │          │
│  │高级  │  │豪华  │  │???   │          │
│  │公寓  │  │住宅  │  │未解锁│          │
│  └──────┘  └──────┘  └──────┘          │
└─────────────────────────────────────────┘
```

### 放置预览

```
┌─────────────────────────────────────────┐
│                                         │
│        ┌───┬───┬───┐                    │
│        │   │   │   │                    │
│        ├───┼───┼───┤                    │
│        │   │ 🏗│   │  ← 建筑预览       │
│        ├───┼───┼───┤    (绿色=可放置    │
│        │   │   │   │     红色=不可放置) │
│        └───┴───┴───┘                    │
│                                         │
│  [取消]              [确认建造]         │
└─────────────────────────────────────────┘
```

---

## 资源面板UI

### 资源显示

```
┌─────────────────────────────────────────┐
│  资源面板                               │
├─────────────────────────────────────────┤
│  基础资源:                              │
│  🪵 木材: 1,250/2,000  ████████░░ 80%  │
│  🪨 石材: 850/1,500   ██████░░░░ 56%   │
│  ⛏️ 铁矿: 420/1,000   ████░░░░░░ 42%   │
│  🌾 食物: 2,100/3,000 █████████░ 70%   │
│  💧 水:   1,800/2,500 ████████░░ 72%   │
│  ⚡ 能源: 950/1,200   ████████░░ 79%   │
├─────────────────────────────────────────┤
│  加工资源:                              │
│  🔩 钢材: 180/500    ███░░░░░░░ 36%    │
│  🪵 木材加工品: 320  ██████░░░░ 64%    │
│  🧵 布料: 95/200     ████░░░░░░ 47%    │
└─────────────────────────────────────────┘
```

---

## 交易界面UI

### 交易中心

```
┌─────────────────────────────────────────┐
│  交易中心                    [我的交易] │
├─────────────────────────────────────────┤
│  [城市间交易]  [全局交易所]             │
├─────────────────────────────────────────┤
│                                         │
│  发起交易                               │
│  ┌─────────────────────────────────────┐│
│  │ 交易对象: [选择玩家...        ▼]   ││
│  │                                     ││
│  │ 我提供:            我请求:          ││
│  │ ┌─────────┐       ┌─────────┐      ││
│  │ │🪵 木材  │  →→→  │⛏️ 铁矿  │      ││
│  │ │ ×100    │       │ ×50     │      ││
│  │ └─────────┘       └─────────┘      ││
│  │                                     ││
│  │ 留言: [请输入交易留言...      ]     ││
│  │                                     ││
│  │ [取消]              [发送交易请求]  ││
│  └─────────────────────────────────────┘│
└─────────────────────────────────────────┘
```

### 全局交易所

```
┌─────────────────────────────────────────┐
│  全局交易所                    [我的订单]│
├─────────────────────────────────────────┤
│  资源: [木材 ▼]  价格: [当前: 15金]    │
├─────────────────────────────────────────┤
│                                         │
│  卖单 (Sell Orders)                     │
│  ┌─────────────────────────────────────┐│
│  │ 数量    单价    总价    操作        ││
│  │ 500     14.5    7,250  [购买]      ││
│  │ 200     15.0    3,000  [购买]      ││
│  │ 1,000   15.5    15,500 [购买]      ││
│  └─────────────────────────────────────┘│
│                                         │
│  买单 (Buy Orders)                      │
│  ┌─────────────────────────────────────┐│
│  │ 数量    单价    总价    操作        ││
│  │ 300     14.0    4,200  [出售]      ││
│  │ 800     13.5    10,800 [出售]      ││
│  └─────────────────────────────────────┘│
│                                         │
│  我的挂单:                              │
│  数量: [____] 单价: [____] [挂买单/卖单]│
└─────────────────────────────────────────┘
```

---

## 任务界面UI

### 任务列表

```
┌─────────────────────────────────────────┐
│  任务中心                               │
├─────────────────────────────────────────┤
│  [主线任务] [支线任务] [每日] [每周]    │
├─────────────────────────────────────────┤
│                                         │
│  主线任务                               │
│  ┌─────────────────────────────────────┐│
│  │ ● 工业革命 (第二幕)               ││
│  │   发展加工制造业                    ││
│  │   ■■■■□□□□□□ 40%                  ││
│  │   • 研究高炉技术 ✓                 ││
│  │   • 建造钢铁厂 (0/1)              ││
│  │   • 生产钢材 (0/50)               ││
│  │   [查看详情]                       ││
│  └─────────────────────────────────────┘│
│                                         │
│  ┌─────────────────────────────────────┐│
│  │ ○ 繁荣之路 (第二幕)               ││
│  │   人口达到500人                    ││
│  │   ■□□□□□□□□□ 10%                  ││
│  │   [查看详情]                       ││
│  └─────────────────────────────────────┘│
└─────────────────────────────────────────┘
```

---

## 科技树界面UI

```
┌─────────────────────────────────────────┐
│  科技树                                 │
├─────────────────────────────────────────┤
│  [农业] [采矿] [制造] [商业] [基建]     │
├─────────────────────────────────────────┤
│                                         │
│            ┌─────────┐                  │
│            │基础农业 │ ← 已研究        │
│            └────┬────┘                  │
│                 │                       │
│         ┌───────┴───────┐               │
│         ▼               ▼               │
│    ┌─────────┐    ┌─────────┐           │
│    │灌溉技术 │    │轮作技术 │           │
│    │ 研究中  │    │ 未解锁  │           │
│    │ 60%     │    │         │           │
│    └─────────┘    └─────────┘           │
│                                         │
│  当前研究: 灌溉技术                     │
│  进度: ████████░░ 60%                   │
│  预计完成: 2小时30分                     │
│  [取消研究]                             │
└─────────────────────────────────────────┘
```

---

## 移动端适配

### 触屏操作

```csharp
public class TouchControls
{
    // 单指拖动 - 移动视角
    public void OnSingleTouchDrag(Vector2 delta)
    {
        camera.transform.position += new Vector3(-delta.x, 0, -delta.y) * dragSpeed;
    }

    // 双指缩放 - 缩放视角
    public void OnPinch(float scaleFactor)
    {
        camera.orthographicSize /= scaleFactor;
        camera.orthographicSize = Mathf.Clamp(camera.orthographicSize, minZoom, maxZoom);
    }

    // 双指旋转 - 旋转视角
    public void OnTwoFingerRotate(float angle)
    {
        camera.transform.Rotate(0, angle, 0);
    }

    // 点击 - 选择/放置
    public void OnTap(Vector2 position)
    {
        Ray ray = camera.ScreenPointToRay(position);
        if (Physics.Raycast(ray, out RaycastHit hit))
        {
            SelectObject(hit.collider.gameObject);
        }
    }

    // 长按 - 显示信息
    public void OnLongPress(Vector2 position)
    {
        ShowInfoPanel(position);
    }
}
```

### UI缩放适配

```csharp
public class UIAdapter
{
    // 根据屏幕尺寸调整UI
    public void AdaptUI()
    {
        float screenRatio = (float)Screen.width / Screen.height;

        if (screenRatio < 0.6f)  // 窄屏手机
        {
            ApplyMobileLayout();
        }
        else if (screenRatio < 0.8f)  // 宽屏手机/小平板
        {
            ApplyTabletLayout();
        }
        else  // 平板/PC
        {
            ApplyDesktopLayout();
        }
    }

    // 安全区域适配
    public void ApplySafeArea()
    {
        Rect safeArea = Screen.safeArea;

        // 调整UI元素位置
        topPanel.anchorMin = new Vector2(0, safeArea.yMax / Screen.height);
        bottomPanel.anchorMax = new Vector2(1, safeArea.yMin / Screen.height);
    }
}
```

---

## 动画与反馈

### UI动画类型

```csharp
public class UIAnimations
{
    // 淡入淡出
    public IEnumerator FadeIn(CanvasGroup group, float duration)
    {
        float elapsed = 0;
        while (elapsed < duration)
        {
            group.alpha = elapsed / duration;
            elapsed += Time.deltaTime;
            yield return null;
        }
        group.alpha = 1;
    }

    // 滑入滑出
    public IEnumerator SlideIn(RectTransform panel, Vector2 targetPos, float duration)
    {
        Vector2 startPos = panel.anchoredPosition;
        float elapsed = 0;
        while (elapsed < duration)
        {
            panel.anchoredPosition = Vector2.Lerp(startPos, targetPos, elapsed / duration);
            elapsed += Time.deltaTime;
            yield return null;
        }
        panel.anchoredPosition = targetPos;
    }

    // 弹出效果
    public IEnumerator PopIn(RectTransform target, float duration)
    {
        Vector3 originalScale = target.localScale;
        target.localScale = Vector3.zero;

        float elapsed = 0;
        while (elapsed < duration)
        {
            float t = elapsed / duration;
            float scale = Mathf.Sin(t * Mathf.PI * 0.5f);  // 缓动效果
            target.localScale = originalScale * scale;
            elapsed += Time.deltaTime;
            yield return null;
        }
        target.localScale = originalScale;
    }
}
```

### 操作反馈

```csharp
public class FeedbackSystem
{
    // 震动反馈（移动端）
    public void HapticFeedback(HapticType type)
    {
#if UNITY_IOS || UNITY_ANDROID
        switch (type)
        {
            case HapticType.Light:
                Handheld.Vibrate();  // 轻微震动
                break;
            case HapticType.Medium:
                // 中等震动
                break;
            case HapticType.Heavy:
                // 强烈震动
                break;
        }
#endif
    }

    // 音效反馈
    public void PlaySound(SoundType type)
    {
        audioSource.PlayOneShot(GetSoundClip(type));
    }

    // 视觉反馈
    public void ShowFloatingText(Vector3 worldPos, string text, Color color)
    {
        var textObj = Instantiate(floatingTextPrefab, worldPos, Quaternion.identity);
        textObj.GetComponent<TextMeshPro>().text = text;
        textObj.GetComponent<TextMeshPro>().color = color;
        // 淡出动画
        StartCoroutine(FadeOutAndDestroy(textObj));
    }
}
```

---

## 通知与提示

### 通知类型

```csharp
public enum NotificationStyle
{
    Toast,          // 短暂提示（3秒自动消失）
    Banner,         // 横幅提示（可点击展开）
    Modal,          // 模态弹窗（需要确认）
    Push            // 推送通知（应用外）
}
```

### 通知UI

```
┌─────────────────────────────────────────┐
│  🎉 任务完成！                          │
│  "工业革命"已完成，奖励已发放          │
│  [查看奖励]                    [关闭]   │
└─────────────────────────────────────────┘
```
