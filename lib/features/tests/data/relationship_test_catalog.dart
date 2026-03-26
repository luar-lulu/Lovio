import '../domain/relationship_test_models.dart';

const relationshipTestCatalog = <RelationshipTestDefinition>[
  RelationshipTestDefinition(
    id: 'mbti_official',
    title: 'MBTI 官方测试',
    subtitle: '16Personalities · 官网完整版',
    description: 'MBTI 已切换为官方入口：点击后直接去 16Personalities 做完整测试，结果建议回填到关系画像里。',
    dimensions: ['外倾能量', '抽象直觉', '理性判断', '秩序偏好'],
    questions: [
      RelationshipTestQuestion(
        prompt: '周末忽然空出半天，你更容易先想做什么？',
        options: [
          RelationshipTestOption(
            label: '马上约人，出去逛逛或找点热闹事做',
            weights: {'外倾能量': 1.0, '抽象直觉': 0.2},
          ),
          RelationshipTestOption(
            label: '先看自己状态，可能想安静待一会儿',
            weights: {'外倾能量': 0.15, '秩序偏好': 0.3},
          ),
          RelationshipTestOption(
            label: '会先列一下想做的事，再选最舒服的一件',
            weights: {'秩序偏好': 0.8, '外倾能量': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '和别人聊天时，你通常更像哪种节奏？',
        options: [
          RelationshipTestOption(
            label: '边聊边想，想到什么就会接着往外说',
            weights: {'外倾能量': 1.0, '抽象直觉': 0.3},
          ),
          RelationshipTestOption(
            label: '会先在心里过一遍，再慢慢表达出来',
            weights: {'外倾能量': 0.2, '理性判断': 0.4},
          ),
          RelationshipTestOption(
            label: '看对面是谁，熟的人会很放得开',
            weights: {'外倾能量': 0.6, '理性判断': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更容易被哪种内容吸引？',
        options: [
          RelationshipTestOption(
            label: '具体细节、真实场景、能马上用上的东西',
            weights: {'抽象直觉': 0.15, '秩序偏好': 0.5},
          ),
          RelationshipTestOption(
            label: '概念、隐喻、趋势、背后的可能性',
            weights: {'抽象直觉': 1.0, '外倾能量': 0.2},
          ),
          RelationshipTestOption(
            label: '只要讲得有意思，具体或抽象都行',
            weights: {'抽象直觉': 0.6, '外倾能量': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '旅行前你更像哪种人？',
        options: [
          RelationshipTestOption(
            label: '行程最好先定清楚，不然会有点慌',
            weights: {'秩序偏好': 1.0, '理性判断': 0.4},
          ),
          RelationshipTestOption(
            label: '大方向定好就行，路上再看心情调整',
            weights: {'秩序偏好': 0.2, '抽象直觉': 0.7},
          ),
          RelationshipTestOption(
            label: '会列几个备选，既不太死也不太乱',
            weights: {'秩序偏好': 0.7, '理性判断': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '朋友来找你诉苦时，你第一反应更接近哪种？',
        options: [
          RelationshipTestOption(
            label: '先安抚情绪，让对方感觉被接住',
            weights: {'理性判断': 0.2, '外倾能量': 0.5},
          ),
          RelationshipTestOption(
            label: '会想帮对方拆问题，看看能怎么解决',
            weights: {'理性判断': 1.0, '秩序偏好': 0.3},
          ),
          RelationshipTestOption(
            label: '先看对方想要安慰还是建议，再决定怎么回应',
            weights: {'理性判断': 0.7, '抽象直觉': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你做决定时，最常被什么打动？',
        options: [
          RelationshipTestOption(label: '这件事合不合理、值不值得', weights: {'理性判断': 1.0}),
          RelationshipTestOption(
            label: '它会不会让人更舒服、更被照顾',
            weights: {'理性判断': 0.15, '外倾能量': 0.5},
          ),
          RelationshipTestOption(
            label: '我会同时看逻辑和感受，尽量找平衡',
            weights: {'理性判断': 0.7, '秩序偏好': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '面对截止时间，你更像哪一种？',
        options: [
          RelationshipTestOption(
            label: '提早开始，越临近 deadline 越想提前收尾',
            weights: {'秩序偏好': 1.0, '理性判断': 0.4},
          ),
          RelationshipTestOption(
            label: '前期会酝酿，到最后一段时间冲刺输出',
            weights: {'秩序偏好': 0.2, '抽象直觉': 0.5},
          ),
          RelationshipTestOption(
            label: '看事情大小，小事随性，大事会提前做',
            weights: {'秩序偏好': 0.6, '理性判断': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更容易注意到什么？',
        options: [
          RelationshipTestOption(
            label: '眼前具体发生了什么，谁做了什么',
            weights: {'抽象直觉': 0.15, '理性判断': 0.3},
          ),
          RelationshipTestOption(
            label: '事情背后的情绪流向和潜在趋势',
            weights: {'抽象直觉': 1.0, '外倾能量': 0.2},
          ),
          RelationshipTestOption(
            label: '两者都会看，但我会先抓重点',
            weights: {'抽象直觉': 0.6, '理性判断': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '如果计划突然被改，你通常会？',
        options: [
          RelationshipTestOption(
            label: '有点烦，但会立刻重排新的方案',
            weights: {'秩序偏好': 0.9, '理性判断': 0.5},
          ),
          RelationshipTestOption(
            label: '反而会觉得有点刺激，新的也不错',
            weights: {'秩序偏好': 0.1, '抽象直觉': 0.8},
          ),
          RelationshipTestOption(
            label: '看是谁改的、为什么改，再决定心情',
            weights: {'理性判断': 0.6, '外倾能量': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '在群体里，你更自然扮演什么角色？',
        options: [
          RelationshipTestOption(
            label: '活跃气氛的人，能把大家带起来',
            weights: {'外倾能量': 1.0},
          ),
          RelationshipTestOption(
            label: '观察和补位的人，不一定最吵但会留意全场',
            weights: {'外倾能量': 0.2, '抽象直觉': 0.5},
          ),
          RelationshipTestOption(
            label: '组织流程的人，让事情顺利往前走',
            weights: {'秩序偏好': 0.9, '理性判断': 0.5},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更相信哪种表达？',
        options: [
          RelationshipTestOption(
            label: '可验证的事实和具体例子',
            weights: {'理性判断': 0.8, '抽象直觉': 0.1},
          ),
          RelationshipTestOption(label: '直觉上的判断和整体感觉', weights: {'抽象直觉': 1.0}),
          RelationshipTestOption(
            label: '先有直觉，再找事实印证它',
            weights: {'抽象直觉': 0.7, '理性判断': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '安排约会时，你更在意哪件事？',
        options: [
          RelationshipTestOption(label: '流程顺、时间稳、别太临时', weights: {'秩序偏好': 1.0}),
          RelationshipTestOption(
            label: '要有点惊喜和新鲜感，别太模板化',
            weights: {'抽象直觉': 0.8, '外倾能量': 0.4},
          ),
          RelationshipTestOption(
            label: '最重要是两个人状态舒服，别有压力',
            weights: {'理性判断': 0.4, '外倾能量': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '当别人说话绕来绕去时，你会？',
        options: [
          RelationshipTestOption(
            label: '希望对方快点讲重点',
            weights: {'理性判断': 0.9, '秩序偏好': 0.4},
          ),
          RelationshipTestOption(
            label: '会听听他的语气和背后真正想表达什么',
            weights: {'抽象直觉': 0.7, '外倾能量': 0.4},
          ),
          RelationshipTestOption(
            label: '先耐心听一会儿，再想办法帮他收束',
            weights: {'理性判断': 0.6, '秩序偏好': 0.5},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '收到一个新任务时，你更容易先问什么？',
        options: [
          RelationshipTestOption(
            label: '目标是什么、标准是什么、什么时候交',
            weights: {'秩序偏好': 0.9, '理性判断': 0.6},
          ),
          RelationshipTestOption(
            label: '它为什么重要、背后想实现什么',
            weights: {'抽象直觉': 1.0},
          ),
          RelationshipTestOption(
            label: '谁会参与、彼此怎么配合更顺',
            weights: {'外倾能量': 0.6, '理性判断': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你做事时更喜欢哪种状态？',
        options: [
          RelationshipTestOption(
            label: '边做边和人交流，会更有动力',
            weights: {'外倾能量': 1.0, '秩序偏好': 0.3},
          ),
          RelationshipTestOption(
            label: '先一个人沉进去，整理好再交流',
            weights: {'外倾能量': 0.15, '理性判断': 0.4},
          ),
          RelationshipTestOption(
            label: '前半段自己做，后半段再一起对齐',
            weights: {'外倾能量': 0.5, '秩序偏好': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '一段关系让你安心，通常靠什么？',
        options: [
          RelationshipTestOption(
            label: '彼此说得清楚、规则清楚、节奏稳定',
            weights: {'秩序偏好': 0.9, '理性判断': 0.4},
          ),
          RelationshipTestOption(
            label: '能懂彼此那些说不出口的东西',
            weights: {'抽象直觉': 0.8, '外倾能量': 0.4},
          ),
          RelationshipTestOption(
            label: '遇事能一起拆问题，不会彼此内耗',
            weights: {'理性判断': 0.9, '秩序偏好': 0.3},
          ),
        ],
      ),
    ],
    externalUrl: 'https://www.16personalities.com/free-personality-test',
  ),
  RelationshipTestDefinition(
    id: 'xp_official',
    title: 'XP / 心动偏好题库',
    subtitle: '16 题 · 亲密触发点与关系需求',
    description: '这份题会更细地看你在安全感、仪式感、身体亲近、新鲜感、被理解感上的偏好，适合放进恋爱画像里看你们的甜蜜触发器。',
    dimensions: ['被理解感', '新鲜感', '安全感', '身体亲近', '仪式感'],
    questions: [
      RelationshipTestQuestion(
        prompt: '哪种瞬间最容易让你忽然心软下来？',
        options: [
          RelationshipTestOption(
            label: '对方一下就懂我没说出口的情绪',
            weights: {'被理解感': 1.0, '安全感': 0.3},
          ),
          RelationshipTestOption(
            label: '对方突然安排了一个有点惊喜的小体验',
            weights: {'新鲜感': 1.0, '仪式感': 0.4},
          ),
          RelationshipTestOption(
            label: '对方很稳地接住了我的疲惫和脆弱',
            weights: {'安全感': 1.0, '被理解感': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更喜欢哪种被爱的方式？',
        options: [
          RelationshipTestOption(
            label: '说出来，让我听见你在意我',
            weights: {'被理解感': 0.5, '仪式感': 0.3},
          ),
          RelationshipTestOption(
            label: '拥抱、牵手、自然靠近那种身体存在感',
            weights: {'身体亲近': 1.0},
          ),
          RelationshipTestOption(
            label: '认真准备的小细节，会让我很被珍惜',
            weights: {'仪式感': 1.0, '安全感': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '关系有点平的时候，你最想补哪种能量？',
        options: [
          RelationshipTestOption(label: '来点新鲜的、别老是重复日常', weights: {'新鲜感': 1.0}),
          RelationshipTestOption(
            label: '更明确的偏爱和回应，让我知道你还在',
            weights: {'安全感': 0.9, '仪式感': 0.4},
          ),
          RelationshipTestOption(
            label: '多一点专注陪伴和贴近时刻',
            weights: {'身体亲近': 0.7, '被理解感': 0.4},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更容易因为哪种细节记很久？',
        options: [
          RelationshipTestOption(
            label: 'ta 记住了我自己都没太在意的小习惯',
            weights: {'被理解感': 1.0},
          ),
          RelationshipTestOption(
            label: 'ta 特地给一个普通日子加了点小仪式',
            weights: {'仪式感': 1.0, '新鲜感': 0.3},
          ),
          RelationshipTestOption(
            label: 'ta 在我状态差时一直稳稳陪着',
            weights: {'安全感': 1.0},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '约会时你最在意什么？',
        options: [
          RelationshipTestOption(
            label: '有没有新的体验，会不会让人眼前一亮',
            weights: {'新鲜感': 1.0},
          ),
          RelationshipTestOption(
            label: '两个人能不能真正沉下来，认真陪彼此',
            weights: {'被理解感': 0.8, '安全感': 0.4},
          ),
          RelationshipTestOption(
            label: '有没有一点专属感，像“这只属于我们”',
            weights: {'仪式感': 0.9, '身体亲近': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你最吃哪种安慰？',
        options: [
          RelationshipTestOption(
            label: '你不用多说，抱一下就好',
            weights: {'身体亲近': 1.0, '安全感': 0.4},
          ),
          RelationshipTestOption(label: '先让我感觉你是真的懂我', weights: {'被理解感': 1.0}),
          RelationshipTestOption(
            label: '告诉我你会一直站在我这边',
            weights: {'安全感': 1.0, '仪式感': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '如果有一次纪念日，你更希望它像哪种样子？',
        options: [
          RelationshipTestOption(
            label: '不用很贵，但要有设计感和小惊喜',
            weights: {'仪式感': 1.0, '新鲜感': 0.5},
          ),
          RelationshipTestOption(
            label: '简单也可以，只要我们很专注地陪彼此',
            weights: {'被理解感': 0.8, '身体亲近': 0.3},
          ),
          RelationshipTestOption(
            label: '稳定温柔，像是在确认我们一直都在',
            weights: {'安全感': 1.0, '仪式感': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '哪种“偏爱”最让你有感觉？',
        options: [
          RelationshipTestOption(
            label: 'ta 会在别人面前明显站我这边',
            weights: {'安全感': 1.0},
          ),
          RelationshipTestOption(
            label: 'ta 会设计只有我们懂的小暗号和习惯',
            weights: {'仪式感': 0.8, '被理解感': 0.5},
          ),
          RelationshipTestOption(
            label: 'ta 会主动制造一起探索新东西的机会',
            weights: {'新鲜感': 1.0},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更喜欢怎样的贴近节奏？',
        options: [
          RelationshipTestOption(
            label: '高频一点，日常就想多碰一碰、靠一靠',
            weights: {'身体亲近': 1.0},
          ),
          RelationshipTestOption(
            label: '不需要一直贴，但关键时刻一定要在场',
            weights: {'安全感': 0.8, '身体亲近': 0.3},
          ),
          RelationshipTestOption(
            label: '比起频率，我更在意那一下是不是很真',
            weights: {'被理解感': 0.8, '身体亲近': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '关系降温时，你最怕失去哪种东西？',
        options: [
          RelationshipTestOption(
            label: '被明确回应、被坚定选择的感觉',
            weights: {'安全感': 1.0},
          ),
          RelationshipTestOption(
            label: '新鲜感和探索欲，怕关系越来越模板化',
            weights: {'新鲜感': 1.0},
          ),
          RelationshipTestOption(
            label: '那些很私密、很只属于我们的仪式感',
            weights: {'仪式感': 1.0, '被理解感': 0.3},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '哪种聊天最能让你觉得被爱？',
        options: [
          RelationshipTestOption(
            label: 'ta 很认真地追问我今天真正的感受',
            weights: {'被理解感': 1.0},
          ),
          RelationshipTestOption(
            label: 'ta 会很直接地说想我、夸我、偏爱我',
            weights: {'安全感': 0.8, '仪式感': 0.3},
          ),
          RelationshipTestOption(
            label: 'ta 会聊下一次想一起做什么有趣的事',
            weights: {'新鲜感': 0.9, '安全感': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你心里的“高质量陪伴”更像什么？',
        options: [
          RelationshipTestOption(
            label: '认真听我说，也能把我没说出的那部分接住',
            weights: {'被理解感': 1.0, '安全感': 0.3},
          ),
          RelationshipTestOption(
            label: '一起做点新鲜事，产生只属于我们的记忆',
            weights: {'新鲜感': 1.0, '仪式感': 0.3},
          ),
          RelationshipTestOption(
            label: '静静地靠在一起，什么都不做也安心',
            weights: {'身体亲近': 0.8, '安全感': 0.5},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你更容易收藏哪种瞬间？',
        options: [
          RelationshipTestOption(label: '很懂我的一句话', weights: {'被理解感': 1.0}),
          RelationshipTestOption(
            label: '很会拿捏氛围的一次安排',
            weights: {'仪式感': 1.0, '新鲜感': 0.3},
          ),
          RelationshipTestOption(
            label: '很自然的一次拥抱、牵手、靠近',
            weights: {'身体亲近': 1.0},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '如果对方最近很忙，你最想收到什么？',
        options: [
          RelationshipTestOption(
            label: '一句很认真很明确的回应，让我知道没被忽略',
            weights: {'安全感': 1.0},
          ),
          RelationshipTestOption(
            label: '一个小小的补偿安排，让我知道 ta 记得我',
            weights: {'仪式感': 0.8, '安全感': 0.4},
          ),
          RelationshipTestOption(
            label: '哪怕很短，也要有一点真诚的情绪交换',
            weights: {'被理解感': 0.8, '身体亲近': 0.2},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你最愿意为一段关系多花心思在哪儿？',
        options: [
          RelationshipTestOption(label: '让日子更稳，让彼此都很安心', weights: {'安全感': 1.0}),
          RelationshipTestOption(
            label: '让日子更有意思，别变成机械重复',
            weights: {'新鲜感': 1.0},
          ),
          RelationshipTestOption(
            label: '让彼此更懂、更贴近，也更有我们自己的暗号',
            weights: {'被理解感': 0.7, '仪式感': 0.6},
          ),
        ],
      ),
      RelationshipTestQuestion(
        prompt: '你最想从伴侣那里稳定收到什么？',
        options: [
          RelationshipTestOption(label: '被确认、被偏爱、被坚定选择', weights: {'安全感': 1.0}),
          RelationshipTestOption(
            label: '被理解、被读懂、被认真回应',
            weights: {'被理解感': 1.0},
          ),
          RelationshipTestOption(
            label: '被带着探索、被一起点亮新鲜感',
            weights: {'新鲜感': 1.0, '身体亲近': 0.2},
          ),
        ],
      ),
    ],
  ),
];
