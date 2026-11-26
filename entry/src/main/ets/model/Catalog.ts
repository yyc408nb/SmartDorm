import { CompareOp, ConditionSource, Device, DeviceType, LogCategory, MatchMode } from './Types';

export interface SourceMeta {
  source: ConditionSource;
  label: string;
  unit: string;
  min: number;
  max: number;
  step: number;
  hint: string;
}

export const SOURCE_META: SourceMeta[] = [
  { source: ConditionSource.TEMPERATURE, label: '温度', unit: '°C', min: 16, max: 34, step: 0.5, hint: '宿舍空气温度' },
  { source: ConditionSource.HUMIDITY, label: '湿度', unit: '%', min: 20, max: 90, step: 1, hint: '相对湿度' },
  { source: ConditionSource.LUX, label: '光照', unit: 'lx', min: 0, max: 1000, step: 10, hint: '桌面照度' },
  { source: ConditionSource.CO2, label: 'CO₂', unit: 'ppm', min: 400, max: 1600, step: 20, hint: '空气二氧化碳浓度' },
  { source: ConditionSource.PRESENCE, label: '有人', unit: '', min: 0, max: 1, step: 1, hint: '人体存在传感器' },
  { source: ConditionSource.HOUR, label: '时段', unit: '点', min: 0, max: 23, step: 1, hint: '当前小时（0—23）' },
  { source: ConditionSource.DEVICE_ON, label: '设备开启', unit: '', min: 0, max: 1, step: 1, hint: '指定设备是否通电' }
];

export function sourceMeta(source: ConditionSource): SourceMeta {
  for (let i = 0; i < SOURCE_META.length; i++) {
    if (SOURCE_META[i].source === source) {
      return SOURCE_META[i];
    }
  }
  return SOURCE_META[0];
}

export function sourceLabel(source: ConditionSource): string {
  return sourceMeta(source).label;
}

export function opLabel(op: CompareOp): string {
  if (op === CompareOp.GT) {
    return '>';
  }
  if (op === CompareOp.GTE) {
    return '≥';
  }
  if (op === CompareOp.LT) {
    return '<';
  }
  if (op === CompareOp.LTE) {
    return '≤';
  }
  return '=';
}

export function compareOpOptions(): CompareOp[] {
  return [CompareOp.GT, CompareOp.GTE, CompareOp.LT, CompareOp.LTE, CompareOp.EQ];
}

export function deviceTypeLabel(type: DeviceType): string {
  if (type === DeviceType.LIGHT) {
    return '灯光';
  }
  if (type === DeviceType.FAN) {
    return '风扇';
  }
  if (type === DeviceType.AC) {
    return '空调';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '加湿器';
  }
  if (type === DeviceType.CURTAIN) {
    return '窗帘';
  }
  return '插座';
}

export function deviceGlyph(type: DeviceType): string {
  if (type === DeviceType.LIGHT) {
    return '灯';
  }
  if (type === DeviceType.FAN) {
    return '风';
  }
  if (type === DeviceType.AC) {
    return '空';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '湿';
  }
  if (type === DeviceType.CURTAIN) {
    return '帘';
  }
  return '插';
}

export function deviceAccent(type: DeviceType): string {
  if (type === DeviceType.LIGHT) {
    return '#E8C46A';
  }
  if (type === DeviceType.FAN) {
    return '#7FD8C8';
  }
  if (type === DeviceType.AC) {
    return '#8FB8FF';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '#9AD7B4';
  }
  if (type === DeviceType.CURTAIN) {
    return '#C9A7E8';
  }
  return '#F09A7A';
}

export function devicePrimaryValue(device: Device): string {
  if (device.type === DeviceType.LIGHT) {
    return device.power ? device.brightness + '%' : '已关闭';
  }
  if (device.type === DeviceType.FAN) {
    return device.power ? device.speed + '%' : '已关闭';
  }
  if (device.type === DeviceType.AC) {
    return device.power ? device.targetTemp + '°C · ' + acModeLabel(device.mode) : '已关闭';
  }
  if (device.type === DeviceType.HUMIDIFIER) {
    return device.power ? '恒湿 ' + device.brightness + '%' : '已关闭';
  }
  if (device.type === DeviceType.CURTAIN) {
    return '开合 ' + device.position + '%';
  }
  return device.power ? '供电中' : '已断电';
}

export function acModeLabel(mode: string): string {
  if (mode === 'cool') {
    return '制冷';
  }
  if (mode === 'dry') {
    return '除湿';
  }
  if (mode === 'heat') {
    return '制热';
  }
  if (mode === 'auto') {
    return '自动';
  }
  return '送风';
}

export function categoryLabel(category: LogCategory): string {
  if (category === LogCategory.AUTO) {
    return '自动';
  }
  if (category === LogCategory.MANUAL) {
    return '手动';
  }
  return '系统';
}

export function matchModeLabel(mode: MatchMode): string {
  return mode === MatchMode.ALL ? '满足全部条件' : '满足任一条件';
}

export function priorityLabel(priority: number): string {
  if (priority >= 3) {
    return '高';
  }
  if (priority === 2) {
    return '中';
  }
  return '低';
}
