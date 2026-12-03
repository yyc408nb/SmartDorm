const assert = require('assert');
const { createDefaultState } = require('../build-ts/core/Defaults');
const {
  runAutomation,
  runScene,
  manualToggleDevice,
  setDeviceOnline,
  evaluateRule,
  validateDraft,
  comfortScore,
  totalPower,
  buildContext
} = require('../build-ts/core/RuleEngine');
const { ConditionSource, CompareOp, MatchMode } = require('../build-ts/model/Types');

const at20 = new Date(2026, 11, 3, 20, 0, 0).getTime();
let passed = 0;

function test(name, fn) {
  try {
    fn();
    passed++;
    console.log('PASS  ' + name);
  } catch (err) {
    console.error('FAIL  ' + name);
    console.error(err.message);
    process.exitCode = 1;
  }
}

function find(state, id) {
  return state.devices.find((d) => d.id === id);
}

test('正常：高温 + 有人在寝触发降温规则', () => {
  const state = createDefaultState();
  state.sensors.temperature = 28.2;
  state.sensors.presence = true;
  state.rules.forEach((r) => { r.lastTriggeredAt = 0; });
  const result = runAutomation(state, at20, true);
  const ac = find(state, 'dev_ac');
  const fan = find(state, 'dev_fan');
  assert.equal(ac.power, true, '空调应开启');
  assert.equal(ac.targetTemp, 25, '空调应设为 25°C');
  assert.equal(fan.power, true, '风扇应开启');
  assert.ok(result.executedRules.some((r) => r.id === 'rule_cooling'), '降温规则应执行');
  assert.ok(result.logs.some((l) => l.title.includes('高温自动降温')), '应产生自动化日志');
  assert.ok(state.automationToday >= 10, '自动化次数应增加');
});

test('边界：温度恰好 27.5°C 时 > 条件不成立', () => {
  const state = createDefaultState();
  state.sensors.temperature = 27.5;
  state.sensors.presence = true;
  state.rules.forEach((r) => { r.lastTriggeredAt = 0; });
  const rule = state.rules.find((r) => r.id === 'rule_cooling');
  const evaluation = evaluateRule(rule, buildContext(state, at20), true);
  assert.equal(evaluation.matched, false, '等于阈值不应触发严格大于');
});

test('边界：冷却时间恰好结束时可再次执行', () => {
  const state = createDefaultState();
  state.sensors.temperature = 29;
  state.sensors.presence = true;
  const rule = state.rules.find((r) => r.id === 'rule_cooling');
  rule.lastTriggeredAt = at20 - rule.cooldownSec * 1000;
  const evaluation = evaluateRule(rule, buildContext(state, at20), false);
  assert.equal(evaluation.blockedByCooldown, false, '恰好达到冷却时长应放行');
});

test('异常：离线插座动作被跳过，其余动作仍执行', () => {
  const state = createDefaultState();
  state.sensors.presence = false;
  state.rules.forEach((r) => { r.lastTriggeredAt = 0; });
  const socket = find(state, 'dev_socket');
  assert.equal(socket.online, false, '种子数据中插座应离线');
  const result = runAutomation(state, at20, true);
  const away = result.executedRules.find((r) => r.id === 'rule_away');
  assert.ok(away, '离寝规则应执行其余在线设备');
  const socketOutcome = result.outcomes.find((o) => o.action.deviceId === 'dev_socket');
  assert.equal(socketOutcome.applied, false, '插座动作应失败');
  assert.ok(socketOutcome.reason.includes('离线'), '失败原因应说明离线');
  assert.equal(find(state, 'dev_main_light').power, false, '主灯应关闭');
});

test('冲突：高优先级规则占用设备后低优先级规则让行', () => {
  const state = createDefaultState();
  state.rules = [
    {
      id: 'r_high', name: '高优先级', enabled: true, matchMode: MatchMode.ALL,
      conditions: [{ id: 'c1', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 20, deviceId: '' }],
      actions: [{ id: 'a1', deviceId: 'dev_main_light', power: true, value: 90, mode: '' }],
      cooldownSec: 0, priority: 3, lastTriggeredAt: 0, runCount: 0, createdAt: at20
    },
    {
      id: 'r_low', name: '低优先级', enabled: true, matchMode: MatchMode.ALL,
      conditions: [{ id: 'c2', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 20, deviceId: '' }],
      actions: [{ id: 'a2', deviceId: 'dev_main_light', power: true, value: 20, mode: '' }],
      cooldownSec: 0, priority: 1, lastTriggeredAt: 0, runCount: 0, createdAt: at20
    }
  ];
  state.sensors.temperature = 25;
  const result = runAutomation(state, at20, true);
  assert.equal(find(state, 'dev_main_light').brightness, 90, '高优先级动作生效');
  assert.ok(result.outcomes.some((o) => !o.applied && o.reason.includes('冲突')), '低优先级应记录冲突让行');
});

test('异常：离线设备手动指令被拒绝并写日志', () => {
  const state = createDefaultState();
  const result = manualToggleDevice(state, 'dev_socket', true, at20);
  assert.equal(result.success, false);
  assert.ok(result.message.includes('离线'));
  assert.equal(state.logs[0].success, false);
  assert.equal(find(state, 'dev_socket').power, false);
});

test('正常：场景执行更新设备与运行次数', () => {
  const state = createDefaultState();
  const before = state.scenes.find((s) => s.id === 'scene_sleep').runCount;
  const result = runScene(state, 'scene_sleep', at20);
  assert.ok(result);
  assert.equal(find(state, 'dev_main_light').power, false);
  assert.equal(find(state, 'dev_ac').targetTemp, 27);
  assert.equal(result.scene.runCount, before + 1);
  assert.equal(result.log.success, true);
});

test('边界：空条件草稿校验失败', () => {
  const state = createDefaultState();
  const draft = {
    id: '', name: '', enabled: true, matchMode: MatchMode.ALL,
    conditions: [], actions: [], cooldownSec: 300, priority: 2
  };
  const validation = validateDraft(draft, state.devices);
  assert.equal(validation.valid, false);
  assert.ok(validation.errors.length >= 3, '应报告名称、条件、动作三类错误');
});

test('异常：越界阈值被校验拦截', () => {
  const state = createDefaultState();
  const draft = {
    id: '', name: '测试', enabled: true, matchMode: MatchMode.ALL,
    conditions: [{ id: 'c', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 99, deviceId: '' }],
    actions: [{ id: 'a', deviceId: 'dev_ac', power: true, value: 25, mode: '' }],
    cooldownSec: 300, priority: 2
  };
  const validation = validateDraft(draft, state.devices);
  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some((e) => e.includes('阈值')));
});

test('异常：空调动作温度越界被校验拦截', () => {
  const state = createDefaultState();
  const draft = {
    id: '', name: '温度动作', enabled: true, matchMode: MatchMode.ALL,
    conditions: [{ id: 'c', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 28, deviceId: '' }],
    actions: [{ id: 'a', deviceId: 'dev_ac', power: true, value: 60, mode: '' }],
    cooldownSec: 300, priority: 2
  };
  const validation = validateDraft(draft, state.devices);
  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some((e) => e.includes('16—30')));
});

test('边界：冷却 0 秒允许连续执行', () => {
  const state = createDefaultState();
  state.rules = [{
    id: 'r_zero', name: '零冷却', enabled: true, matchMode: MatchMode.ALL,
    conditions: [{ id: 'c', source: ConditionSource.TEMPERATURE, op: CompareOp.GT, value: 20, deviceId: '' }],
    actions: [{ id: 'a', deviceId: 'dev_main_light', power: true, value: 50, mode: '' }],
    cooldownSec: 0, priority: 2, lastTriggeredAt: at20 - 1, runCount: 0, createdAt: at20
  }];
  const evaluation = evaluateRule(state.rules[0], buildContext(state, at20), false);
  assert.equal(evaluation.blockedByCooldown, false);
});

test('正常：舒适度与功率计算合理', () => {
  const state = createDefaultState();
  const score = comfortScore(state);
  assert.ok(score >= 70 && score <= 100, '默认环境舒适度应在 70—100');
  const power = totalPower(state.devices);
  assert.ok(power > 0, '应统计在线且开启设备的功率');
});

test('持久化：JSON 往返后关键字段保持一致', () => {
  const state = createDefaultState();
  state.sensors.temperature = 23.7;
  state.devices[0].power = true;
  const restored = JSON.parse(JSON.stringify(state));
  assert.equal(restored.sensors.temperature, 23.7);
  assert.equal(restored.devices[0].power, true);
  assert.equal(restored.rules.length, state.rules.length);
  assert.equal(restored.schemaVersion, 1);
});

console.log('\n' + passed + ' tests passed');
