/**
 * 栖光 · 智能宿舍场景编排
 * 纯业务数据模型（不依赖 ArkUI / HarmonyOS API），可被应用与 Node 测试共同复用。
 */

export enum DeviceType {
  LIGHT = 'light',
  FAN = 'fan',
  AC = 'ac',
  HUMIDIFIER = 'humidifier',
  CURTAIN = 'curtain',
  SOCKET = 'socket'
}

export enum ConditionSource {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  LUX = 'lux',
  CO2 = 'co2',
  PRESENCE = 'presence',
  HOUR = 'hour',
  DEVICE_ON = 'deviceOn'
}

export enum CompareOp {
  GT = 'gt',
  GTE = 'gte',
  LT = 'lt',
  LTE = 'lte',
  EQ = 'eq'
}

export enum MatchMode {
  ALL = 'all',
  ANY = 'any'
}

export enum LogCategory {
  AUTO = 'auto',
  MANUAL = 'manual',
  SYSTEM = 'system'
}

export interface Device {
  id: string;
  name: string;
  type: DeviceType;
  room: string;
  online: boolean;
  power: boolean;
  brightness: number;
  speed: number;
  targetTemp: number;
  position: number;
  mode: string;
  powerDraw: number;
  todayOnMinutes: number;
  updatedAt: number;
}

export interface SensorState {
  temperature: number;
  humidity: number;
  lux: number;
  co2: number;
  presence: boolean;
  updatedAt: number;
}

export interface Condition {
  id: string;
  source: ConditionSource;
  op: CompareOp;
  value: number;
  deviceId: string;
}

export interface RuleAction {
  id: string;
  deviceId: string;
  power: boolean;
  value: number;
  mode: string;
}

export interface AutomationRule {
  id: string;
  name: string;
  enabled: boolean;
  matchMode: MatchMode;
  conditions: Condition[];
  actions: RuleAction[];
  cooldownSec: number;
  priority: number;
  lastTriggeredAt: number;
  runCount: number;
  createdAt: number;
}

export interface Scene {
  id: string;
  name: string;
  subtitle: string;
  icon: string;
  gradientStart: string;
  gradientEnd: string;
  actions: RuleAction[];
  lastRunAt: number;
  runCount: number;
}

export interface LogEntry {
  id: string;
  timestamp: number;
  category: LogCategory;
  title: string;
  detail: string;
  ruleId: string;
  success: boolean;
}

export interface AppSettings {
  userName: string;
  dormName: string;
  autoMode: boolean;
  showTips: boolean;
}

export interface AppState {
  schemaVersion: number;
  sensors: SensorState;
  devices: Device[];
  rules: AutomationRule[];
  scenes: Scene[];
  logs: LogEntry[];
  settings: AppSettings;
  energyToday: number;
  automationToday: number;
  lastSavedAt: number;
}

export interface ConditionResult {
  condition: Condition;
  actual: number;
  matched: boolean;
  label: string;
}

export interface RuleEvaluation {
  rule: AutomationRule;
  matched: boolean;
  results: ConditionResult[];
  blockedByCooldown: boolean;
  summary: string;
}

export interface ActionOutcome {
  action: RuleAction;
  applied: boolean;
  reason: string;
  deviceName: string;
}

export interface AutomationResult {
  executedRules: AutomationRule[];
  skippedRules: AutomationRule[];
  outcomes: ActionOutcome[];
  logs: LogEntry[];
  matchedCount: number;
  message: string;
}

export interface SceneResult {
  scene: Scene;
  outcomes: ActionOutcome[];
  log: LogEntry;
  message: string;
}

export interface ValidationResult {
  valid: boolean;
  errors: string[];
}

export interface RuleDraft {
  id: string;
  name: string;
  enabled: boolean;
  matchMode: MatchMode;
  conditions: Condition[];
  actions: RuleAction[];
  cooldownSec: number;
  priority: number;
}

export function makeId(prefix: string): string {
  return prefix + '_' + Date.now().toString(36) + '_' + Math.floor(Math.random() * 100000).toString(36);
}

export function cloneViaJson<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T;
}

export function formatClock(timestamp: number): string {
  const d = new Date(timestamp);
  const hh = d.getHours().toString().padStart(2, '0');
  const mm = d.getMinutes().toString().padStart(2, '0');
  return hh + ':' + mm;
}

export function formatDateLabel(timestamp: number): string {
  const d = new Date(timestamp);
  const now = new Date();
  const sameDay = d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth() &&
    d.getDate() === now.getDate();
  if (sameDay) {
    return '今天';
  }
  return (d.getMonth() + 1).toString().padStart(2, '0') + '月' + d.getDate().toString().padStart(2, '0') + '日';
}

export function formatDuration(minutes: number): string {
  if (minutes < 60) {
    return Math.round(minutes) + ' 分钟';
  }
  const h = Math.floor(minutes / 60);
  const m = Math.round(minutes % 60);
  return h + ' 小时 ' + m + ' 分';
}
