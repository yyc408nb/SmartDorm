import {
  AppState,
  AutomationRule,
  CompareOp,
  ConditionSource,
  Device,
  DeviceType,
  LogCategory,
  LogEntry,
  MatchMode,
  RuleAction,
  Scene,
  SensorState
} from '../model/Types';

function ago(minutes: number): number {
  return Date.now() - minutes * 60 * 1000;
}

function action(id: string, deviceId: string, power: boolean, value: number, mode: string = ''): RuleAction {
  return { id: id, deviceId: deviceId, power: power, value: value, mode: mode };
}

export function createSeedDevices(): Device[] {
  return [
    {
      id: 'dev_main_light',
      name: '主灯',
      type: DeviceType.LIGHT,
      room: '学习区',
      online: true,
      power: false,
      brightness: 72,
      speed: 0,
      targetTemp: 0,
      position: 0,
      mode: 'warm',
      powerDraw: 18,
      todayOnMinutes: 126,
      updatedAt: ago(42)
    },
    {
      id: 'dev_desk_light',
      name: '书桌台灯',
      type: DeviceType.LIGHT,
      room: '学习区',
      online: true,
      power: true,
      brightness: 64,
      speed: 0,
      targetTemp: 0,
      position: 0,
      mode: 'focus',
      powerDraw: 9,
      todayOnMinutes: 214,
      updatedAt: ago(8)
    },
    {
      id: 'dev_fan',
      name: '循环扇',
      type: DeviceType.FAN,
      room: '睡眠区',
      online: true,
      power: false,
      brightness: 0,
      speed: 40,
      targetTemp: 0,
      position: 0,
      mode: 'natural',
      powerDraw: 35,
      todayOnMinutes: 86,
      updatedAt: ago(66)
    },
    {
      id: 'dev_ac',
      name: '空调',
      type: DeviceType.AC,
      room: '睡眠区',
      online: true,
      power: false,
      brightness: 0,
      speed: 0,
      targetTemp: 26,
      position: 0,
      mode: 'cool',
      powerDraw: 760,
      todayOnMinutes: 152,
      updatedAt: ago(58)
    },
    {
      id: 'dev_humidifier',
      name: '加湿器',
      type: DeviceType.HUMIDIFIER,
      room: '睡眠区',
      online: true,
      power: true,
      brightness: 45,
      speed: 0,
      targetTemp: 0,
      position: 0,
      mode: 'auto',
      powerDraw: 24,
      todayOnMinutes: 188,
      updatedAt: ago(30)
    },
    {
      id: 'dev_curtain',
      name: '窗帘',
      type: DeviceType.CURTAIN,
      room: '阳台',
      online: true,
      power: true,
      brightness: 0,
      speed: 0,
      targetTemp: 0,
      position: 12,
      mode: 'manual',
      powerDraw: 8,
      todayOnMinutes: 6,
      updatedAt: ago(120)
    },
    {
      id: 'dev_socket',
      name: '书桌插座',
      type: DeviceType.SOCKET,
      room: '学习区',
      online: false,
      power: false,
      brightness: 0,
      speed: 0,
      targetTemp: 0,
      position: 0,
      mode: 'manual',
      powerDraw: 0,
      todayOnMinutes: 0,
      updatedAt: ago(19)
    }
  ];
}

export function createSeedRules(): AutomationRule[] {
  return [
    {
      id: 'rule_cooling',
      name: '高温自动降温',
      enabled: true,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_cool_1', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 27.5, deviceId: '' },
        { id: 'c_cool_2', source: ConditionSource.PRESENCE, op: CompareOp.EQ, value: 1, deviceId: '' }
      ],
      actions: [
        action('a_cool_1', 'dev_ac', true, 25),
        action('a_cool_2', 'dev_fan', true, 55)
      ],
      cooldownSec: 300,
      priority: 3,
      lastTriggeredAt: ago(180),
      runCount: 6,
      createdAt: ago(60 * 24 * 12)
    },
    {
      id: 'rule_eye_care',
      name: '久坐护眼',
      enabled: true,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_eye_1', source: ConditionSource.LUX, op: CompareOp.LT, value: 300, deviceId: '' },
        { id: 'c_eye_2', source: ConditionSource.PRESENCE, op: CompareOp.EQ, value: 1, deviceId: '' },
        { id: 'c_eye_3', source: ConditionSource.HOUR, op: CompareOp.GTE, value: 19, deviceId: '' }
      ],
      actions: [
        action('a_eye_1', 'dev_desk_light', true, 65),
        action('a_eye_2', 'dev_main_light', true, 40)
      ],
      cooldownSec: 600,
      priority: 2,
      lastTriggeredAt: ago(34),
      runCount: 12,
      createdAt: ago(60 * 24 * 9)
    },
    {
      id: 'rule_humidity',
      name: '梅雨除湿',
      enabled: true,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_hum_1', source: ConditionSource.HUMIDITY, op: CompareOp.GT, value: 70, deviceId: '' }
      ],
      actions: [
        action('a_hum_1', 'dev_ac', true, 25, 'dry'),
        action('a_hum_2', 'dev_humidifier', false, 0)
      ],
      cooldownSec: 900,
      priority: 2,
      lastTriggeredAt: ago(60 * 20),
      runCount: 3,
      createdAt: ago(60 * 24 * 7)
    },
    {
      id: 'rule_away',
      name: '离寝节能',
      enabled: true,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_away_1', source: ConditionSource.PRESENCE, op: CompareOp.EQ, value: 0, deviceId: '' }
      ],
      actions: [
        action('a_away_1', 'dev_main_light', false, 0),
        action('a_away_2', 'dev_desk_light', false, 0),
        action('a_away_3', 'dev_ac', false, 0),
        action('a_away_4', 'dev_socket', false, 0)
      ],
      cooldownSec: 120,
      priority: 3,
      lastTriggeredAt: ago(60 * 26),
      runCount: 5,
      createdAt: ago(60 * 24 * 5)
    },
    {
      id: 'rule_morning',
      name: '晨光唤醒',
      enabled: false,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_morn_1', source: ConditionSource.HOUR, op: CompareOp.GTE, value: 7, deviceId: '' },
        { id: 'c_morn_2', source: ConditionSource.HOUR, op: CompareOp.LTE, value: 8, deviceId: '' },
        { id: 'c_morn_3', source: ConditionSource.PRESENCE, op: CompareOp.EQ, value: 1, deviceId: '' }
      ],
      actions: [
        action('a_morn_1', 'dev_curtain', true, 85),
        action('a_morn_2', 'dev_main_light', true, 30)
      ],
      cooldownSec: 1800,
      priority: 1,
      lastTriggeredAt: 0,
      runCount: 0,
      createdAt: ago(60 * 24 * 3)
    },
    {
      id: 'rule_air',
      name: '闷热换气',
      enabled: true,
      matchMode: MatchMode.ALL,
      conditions: [
        { id: 'c_air_1', source: ConditionSource.CO2, op: CompareOp.GT, value: 1000, deviceId: '' }
      ],
      actions: [
        action('a_air_1', 'dev_fan', true, 80)
      ],
      cooldownSec: 600,
      priority: 1,
      lastTriggeredAt: ago(60 * 32),
      runCount: 4,
      createdAt: ago(60 * 24 * 2)
    }
  ];
}

export function createSeedScenes(): Scene[] {
  return [
    {
      id: 'scene_study',
      name: '晚自习归来',
      subtitle: '暖光 · 26°C · 加湿',
      icon: '☾',
      gradientStart: '#D98E5A',
      gradientEnd: '#6E4236',
      actions: [
        action('sa_study_1', 'dev_main_light', true, 62),
        action('sa_study_2', 'dev_desk_light', true, 58),
        action('sa_study_3', 'dev_ac', true, 26),
        action('sa_study_4', 'dev_humidifier', true, 48),
        action('sa_study_5', 'dev_curtain', true, 0)
      ],
      lastRunAt: ago(22),
      runCount: 28
    },
    {
      id: 'scene_movie',
      name: '观影模式',
      subtitle: '暗场 · 柔风 · 低照度',
      icon: '▶',
      gradientStart: '#5E7FB8',
      gradientEnd: '#2F3A55',
      actions: [
        action('sa_movie_1', 'dev_main_light', true, 12),
        action('sa_movie_2', 'dev_desk_light', false, 0),
        action('sa_movie_3', 'dev_curtain', true, 0),
        action('sa_movie_4', 'dev_ac', true, 25),
        action('sa_movie_5', 'dev_fan', true, 28)
      ],
      lastRunAt: ago(60 * 27),
      runCount: 11
    },
    {
      id: 'scene_sleep',
      name: '安睡模式',
      subtitle: '全暗 · 27°C · 静音',
      icon: '☁',
      gradientStart: '#6C6FB0',
      gradientEnd: '#34355C',
      actions: [
        action('sa_sleep_1', 'dev_main_light', false, 0),
        action('sa_sleep_2', 'dev_desk_light', false, 0),
        action('sa_sleep_3', 'dev_humidifier', true, 42),
        action('sa_sleep_4', 'dev_ac', true, 27),
        action('sa_sleep_5', 'dev_fan', false, 0)
      ],
      lastRunAt: ago(60 * 10),
      runCount: 19
    },
    {
      id: 'scene_morning',
      name: '清晨模式',
      subtitle: '拉开窗帘 · 自然唤醒',
      icon: '☀',
      gradientStart: '#5F8F76',
      gradientEnd: '#2F5145',
      actions: [
        action('sa_morn_1', 'dev_curtain', true, 90),
        action('sa_morn_2', 'dev_main_light', true, 28),
        action('sa_morn_3', 'dev_fan', false, 0)
      ],
      lastRunAt: ago(60 * 14),
      runCount: 8
    }
  ];
}

function seedLogs(): LogEntry[] {
  return [
    {
      id: 'log_1',
      timestamp: ago(8),
      category: LogCategory.AUTO,
      title: '久坐护眼已执行',
      detail: '桌面照度 236 lx，低于 300 lx；台灯调至 65%',
      ruleId: 'rule_eye_care',
      success: true
    },
    {
      id: 'log_2',
      timestamp: ago(22),
      category: LogCategory.MANUAL,
      title: '场景「晚自习归来」',
      detail: '5 个设备动作完成，空调设为 26°C',
      ruleId: 'scene_study',
      success: true
    },
    {
      id: 'log_3',
      timestamp: ago(34),
      category: LogCategory.AUTO,
      title: '温度回落，规则待命',
      detail: '当前 26.4°C，未触发「高温自动降温」',
      ruleId: 'rule_cooling',
      success: true
    },
    {
      id: 'log_4',
      timestamp: ago(56),
      category: LogCategory.SYSTEM,
      title: '书桌插座离线',
      detail: '心跳超时，离寝节能中的插座动作将跳过',
      ruleId: '',
      success: false
    },
    {
      id: 'log_5',
      timestamp: ago(96),
      category: LogCategory.AUTO,
      title: 'CO₂ 换气完成',
      detail: '浓度 1080 ppm，循环扇以 80% 运行 12 分钟',
      ruleId: 'rule_air',
      success: true
    },
    {
      id: 'log_6',
      timestamp: ago(60 * 26),
      category: LogCategory.AUTO,
      title: '离寝节能已执行',
      detail: '检测到无人，关闭主灯、台灯、空调',
      ruleId: 'rule_away',
      success: true
    }
  ];
}

export function createDefaultState(): AppState {
  const sensors: SensorState = {
    temperature: 26.4,
    humidity: 58,
    lux: 236,
    co2: 742,
    presence: true,
    updatedAt: ago(1)
  };
  return {
    schemaVersion: 1,
    sensors: sensors,
    devices: createSeedDevices(),
    rules: createSeedRules(),
    scenes: createSeedScenes(),
    logs: seedLogs(),
    settings: {
      userName: '尹岩丛',
      dormName: '24 号楼 · 512',
      autoMode: true,
      showTips: true
    },
    energyToday: 1.86,
    automationToday: 9,
    lastSavedAt: Date.now()
  };
}

export function createComfortSensors(): SensorState {
  return {
    temperature: 25.2,
    humidity: 56,
    lux: 360,
    co2: 620,
    presence: true,
    updatedAt: Date.now()
  };
}

export function createPlaceholderDevice(): Device {
  return {
    id: '',
    name: '设备',
    type: DeviceType.SOCKET,
    room: '',
    online: false,
    power: false,
    brightness: 0,
    speed: 0,
    targetTemp: 0,
    position: 0,
    mode: 'manual',
    powerDraw: 0,
    todayOnMinutes: 0,
    updatedAt: 0
  };
}
