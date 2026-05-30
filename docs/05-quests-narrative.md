# 05 - 任务与剧情系统

## 任务系统概述

任务系统是引导玩家游戏进程、提供目标感和成就感的核心机制。分为三个层级：
1. **主线任务**: 推动城市发展的核心剧情
2. **支线任务**: 提供额外挑战和奖励
3. **成就系统**: 记录玩家里程碑

---

## 主线任务系统

### 主线剧情框架

主线任务围绕城市发展展开，从一个小镇发展为繁荣都市的故事：

```
第一幕：起源
  └── 建立第一个定居点

第二幕：发展
  └── 发展工业与商业

第三幕：扩张
  └── 扩展城市边界

第四幕：繁荣
  └── 建立贸易网络

第五幕：传奇
  └── 成为区域中心
```

### 主线任务示例

#### 第一幕：起源

```csharp
var mainQuests_Act1 = new List<Quest>
{
    new Quest
    {
        Id = "mq_001",
        Name = "新的开始",
        Description = "建立你的第一个定居点",
        Type = QuestType.Main,
        Act = 1,
        Chapter = 1,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Build,
                TargetId = "town_hall",
                Quantity = 1,
                Description = "建造市政厅"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Build,
                TargetId = "house",
                Quantity = 5,
                Description = "建造5栋住宅"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Population,
                Quantity = 20,
                Description = "人口达到20人"
            }
        },

        Rewards = new QuestRewards
        {
            Experience = 100,
            Resources = new Dictionary<string, int>
            {
                {"wood", 50},
                {"stone", 30}
            },
            UnlockedBuildings = new List<string> { "farm", "lumber_mill" }
        },

        NextQuestId = "mq_002"
    },

    new Quest
    {
        Id = "mq_002",
        Name = "自给自足",
        Description = "建立基础资源生产",
        Type = QuestType.Main,
        Act = 1,
        Chapter = 2,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Build,
                TargetId = "farm",
                Quantity = 2,
                Description = "建造2个农场"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Build,
                TargetId = "lumber_mill",
                Quantity = 1,
                Description = "建造1个伐木场"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Resource,
                TargetId = "food",
                Quantity = 100,
                Description = "食物储量达到100"
            }
        },

        Rewards = new QuestRewards
        {
            Experience = 150,
            UnlockedTech = new List<string> { "irrigation" }
        },

        NextQuestId = "mq_003"
    }
};
```

#### 第二幕：发展

```csharp
var mainQuests_Act2 = new List<Quest>
{
    new Quest
    {
        Id = "mq_010",
        Name = "工业革命",
        Description = "发展加工制造业",
        Type = QuestType.Main,
        Act = 2,
        Chapter = 1,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Tech,
                TargetId = "blast_furnace",
                Description = "研究高炉技术"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Build,
                TargetId = "steel_mill",
                Quantity = 1,
                Description = "建造钢铁厂"
            },
            new QuestObjective
            {
                Type = ObjectiveType.Produce,
                TargetId = "steel",
                Quantity = 50,
                Description = "生产50单位钢材"
            }
        },

        Rewards = new QuestRewards
        {
            Experience = 300,
            UnlockedBuildings = new List<string> { "furniture_factory", "textile_mill" }
        }
    }
};
```

---

## 支线任务系统

### 支线任务类型

```csharp
public enum SideQuestType
{
    Collection,     // 收集类
    Construction,   // 建造类
    Production,     // 生产类
    Trade,          // 交易类
    Exploration,    // 探索类
    Challenge,      // 挑战类
    Daily,          // 每日任务
    Weekly          // 每周任务
}
```

### 支线任务示例

#### 收集类任务

```csharp
var collectionQuests = new List<Quest>
{
    new Quest
    {
        Id = "sq_collect_001",
        Name = "木材商人",
        Description = "收集1000单位木材",
        Type = QuestType.Side,
        SideType = SideQuestType.Collection,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Collect,
                TargetId = "wood",
                Quantity = 1000,
                Description = "收集1000木材"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 500,
            Experience = 100
        }
    }
};
```

#### 交易类任务

```csharp
var tradeQuests = new List<Quest>
{
    new Quest
    {
        Id = "sq_trade_001",
        Name = "初次交易",
        Description = "完成你的第一笔玩家交易",
        Type = QuestType.Side,
        SideType = SideQuestType.Trade,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Trade,
                Quantity = 1,
                Description = "完成1次玩家交易"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 200,
            Experience = 50,
            UnlockedFeature = "exchange_access"
        }
    },
    new Quest
    {
        Id = "sq_trade_002",
        Name = "交易达人",
        Description = "累计完成100次交易",
        Type = QuestType.Side,
        SideType = SideQuestType.Trade,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.Trade,
                Quantity = 100,
                Description = "完成100次交易"
            },
            new QuestObjective
            {
                Type = ObjectiveType.TradeVolume,
                Quantity = 10000,
                Description = "交易总额达到10000金币"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 2000,
            Experience = 500,
            Title = "交易大师"
        }
    }
};
```

#### 建造类任务

```csharp
var constructionQuests = new List<Quest>
{
    new Quest
    {
        Id = "sq_build_001",
        Name = "城市规划师",
        Description = "建造50栋建筑",
        Type = QuestType.Side,
        SideType = SideQuestType.Construction,

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.TotalBuildings,
                Quantity = 50,
                Description = "建造50栋建筑"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 1000,
            Experience = 200,
            UnlockedBuilding = "monument"
        }
    }
};
```

### 每日/每周任务

```csharp
var dailyQuests = new List<Quest>
{
    new Quest
    {
        Id = "daily_001",
        Name = "每日收获",
        Description = "收集任意资源100单位",
        Type = QuestType.Side,
        SideType = SideQuestType.Daily,
        ResetTime = TimeSpan.FromDays(1),

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.CollectAny,
                Quantity = 100,
                Description = "收集任意资源100单位"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 100,
            Experience = 50
        }
    },
    new Quest
    {
        Id = "daily_002",
        Name = "市场交易",
        Description = "在交易所完成3次交易",
        Type = QuestType.Side,
        SideType = SideQuestType.Daily,
        ResetTime = TimeSpan.FromDays(1),

        Objectives = new List<QuestObjective>
        {
            new QuestObjective
            {
                Type = ObjectiveType.ExchangeTrade,
                Quantity = 3,
                Description = "完成3次交易所交易"
            }
        },

        Rewards = new QuestRewards
        {
            Gold = 150,
            Experience = 75
        }
    }
};
```

---

## 成就系统

### 成就分类

```csharp
public enum AchievementCategory
{
    Building,       // 建造类
    Population,     // 人口类
    Economy,        // 经济类
    Trade,          // 交易类
    Technology,     // 科技类
    Exploration,    // 探索类
    Special         // 特殊成就
}
```

### 成就列表

```csharp
var achievements = new List<Achievement>
{
    // 建造类
    new Achievement
    {
        Id = "ach_build_001",
        Name = "第一个家",
        Description = "建造第一栋住宅",
        Category = AchievementCategory.Building,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TotalBuildings,
            Category = "residential",
            Value = 1
        },
        Reward = new AchievementReward { Experience = 50, Title = "城市建设者" }
    },
    new Achievement
    {
        Id = "ach_build_002",
        Name = "城市崛起",
        Description = "建造100栋建筑",
        Category = AchievementCategory.Building,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TotalBuildings,
            Value = 100
        },
        Reward = new AchievementReward { Experience = 500, Title = "建筑大师" }
    },

    // 经济类
    new Achievement
    {
        Id = "ach_econ_001",
        Name = "小有积蓄",
        Description = "金币达到10000",
        Category = AchievementCategory.Economy,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.GoldAccumulated,
            Value = 10000
        },
        Reward = new AchievementReward { Experience = 200, Gold = 1000 }
    },
    new Achievement
    {
        Id = "ach_econ_002",
        Name = "百万富翁",
        Description = "金币达到1000000",
        Category = AchievementCategory.Economy,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.GoldAccumulated,
            Value = 1000000
        },
        Reward = new AchievementReward { Experience = 2000, Title = "商业巨头" }
    },

    // 交易类
    new Achievement
    {
        Id = "ach_trade_001",
        Name = "初次交易",
        Description = "完成第一次玩家交易",
        Category = AchievementCategory.Trade,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TotalTrades,
            Value = 1
        },
        Reward = new AchievementReward { Experience = 100 }
    },
    new Achievement
    {
        Id = "ach_trade_002",
        Name = "交易大亨",
        Description = "完成1000次交易",
        Category = AchievementCategory.Trade,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TotalTrades,
            Value = 1000
        },
        Reward = new AchievementReward { Experience = 1000, Title = "交易大亨" }
    },

    // 科技类
    new Achievement
    {
        Id = "ach_tech_001",
        Name = "科技先驱",
        Description = "研究第一个科技",
        Category = AchievementCategory.Technology,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TechResearched,
            Value = 1
        },
        Reward = new AchievementReward { Experience = 100 }
    },
    new Achievement
    {
        Id = "ach_tech_002",
        Name = "科技大师",
        Description = "研究所有科技",
        Category = AchievementCategory.Technology,
        Condition = new AchievementCondition
        {
            Type = AchievementConditionType.TechResearched,
            Value = -1  // -1 表示全部
        },
        Reward = new AchievementReward { Experience = 5000, Title = "科技大师" }
    }
};
```

---

## 任务管理器

```csharp
public class QuestManager
{
    public List<Quest> ActiveQuests;
    public List<Quest> CompletedQuests;
    public Dictionary<string, QuestProgress> QuestProgress;

    public void AcceptQuest(Quest quest)
    {
        if (CanAcceptQuest(quest))
        {
            ActiveQuests.Add(quest);
            QuestProgress[quest.Id] = new QuestProgress(quest);
        }
    }

    public void UpdateProgress(string questId, ObjectiveType type, string targetId, int amount)
    {
        if (QuestProgress.TryGetValue(questId, out var progress))
        {
            foreach (var objective in progress.Objectives)
            {
                if (objective.Type == type && objective.TargetId == targetId)
                {
                    objective.Current += amount;
                    if (objective.Current >= objective.Required)
                    {
                        objective.IsComplete = true;
                    }
                }
            }

            if (progress.AllObjectivesComplete())
            {
                CompleteQuest(questId);
            }
        }
    }

    public void CompleteQuest(string questId)
    {
        var quest = ActiveQuests.Find(q => q.Id == questId);
        if (quest != null)
        {
            GiveRewards(quest.Rewards);
            ActiveQuests.Remove(quest);
            CompletedQuests.Add(quest);

            // 解锁下一个任务
            if (!string.IsNullOrEmpty(quest.NextQuestId))
            {
                var nextQuest = GetQuestById(quest.NextQuestId);
                if (nextQuest != null)
                {
                    AcceptQuest(nextQuest);
                }
            }
        }
    }
}
```

---

## 任务触发机制

### 触发条件类型

```csharp
public enum QuestTriggerType
{
    Auto,           // 自动触发（满足条件自动接取）
    Manual,         // 手动接取（玩家主动接取）
    NPC,            // NPC对话触发
    Event,          // 事件触发
    Time,           // 时间触发（每日/每周重置）
    Achievement     // 成就触发
}
```

### 任务触发示例

```csharp
public class QuestTriggerSystem
{
    public void CheckAutoTriggers()
    {
        // 检查自动触发的任务
        foreach (var quest in availableQuests)
        {
            if (quest.TriggerType == QuestTriggerType.Auto)
            {
                if (MeetsRequirements(quest))
                {
                    questManager.AcceptQuest(quest);
                }
            }
        }
    }

    public void OnBuildingPlaced(string buildingId)
    {
        // 建筑放置时触发相关任务
        foreach (var quest in GetQuestsByTrigger(QuestTriggerType.Event))
        {
            if (quest.TriggerEvent == "building_placed"
                && quest.TriggerParam == buildingId)
            {
                questManager.AcceptQuest(quest);
            }
        }
    }

    public void OnResourceCollected(string resourceId, int amount)
    {
        // 资源收集时更新任务进度
        foreach (var quest in questManager.ActiveQuests)
        {
            questManager.UpdateProgress(
                quest.Id,
                ObjectiveType.Collect,
                resourceId,
                amount
            );
        }
    }
}
```

---

## 剧情驱动机制

### 剧情事件系统

```csharp
public class StoryEvent
{
    public string Id;
    public string Title;
    public string Description;
    public string Narrative;  // 剧情文本
    public List<DialogueLine> Dialogues;

    public StoryEventTrigger Trigger;
    public List<StoryEventChoice> Choices;
}

public class StoryEventChoice
{
    public string Text;
    public string Effect;  // 选择效果
    public string NextEventId;  // 下一个剧情事件
}
```

### 剧情示例

```csharp
var storyEvents = new List<StoryEvent>
{
    new StoryEvent
    {
        Id = "story_001",
        Title = "城市的黎明",
        Description = "你的城市刚刚建立",
        Narrative = "当第一缕阳光洒在这片土地上，你意识到这里将成为无数人的家园...",
        Dialogues = new List<DialogueLine>
        {
            new DialogueLine
            {
                Speaker = "市长顾问",
                Text = "市长先生，我们的城市刚刚建立，需要尽快建造基础设施。"
            },
            new DialogueLine
            {
                Speaker = "玩家",
                Text = "我明白了，让我们从建造住宅和农场开始吧。"
            }
        },
        Choices = new List<StoryEventChoice>
        {
            new StoryEventChoice
            {
                Text = "优先发展农业",
                Effect = "farm_bonus_10",
                NextEventId = "story_002a"
            },
            new StoryEventChoice
            {
                Text = "优先发展工业",
                Effect = "mine_bonus_10",
                NextEventId = "story_002b"
            }
        }
    }
};
```
