// 실제 JSX를 불러오되 Premiere의 선택과 효과 속성만 모의로 제공한다.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const file = path.join(__dirname, '../macos/korean/host.jsx');
const ctx = {};
vm.runInNewContext(fs.readFileSync(file, 'utf8'), ctx, {filename: file});
const decoder = new TextDecoder('macintosh');
const broken = name => decoder.decode(Buffer.from(name, 'utf8'));
const names = Object.values(ctx.AIR_MAC_NAMES);
assert.equal(new Set(names).size, 41);
for (const name of names) {
    assert.equal(ctx.air_propName({displayName: broken(name)}), name);
    assert.equal(ctx.air_propName({displayName: name}), name);
}
assert.equal(ctx.air_propName({displayName: 'Custom'}), 'Custom');
assert.equal(ctx.air_propName({displayName: undefined}), undefined);

const sample = {
    '전체 강도': 100, '피부 매끄럽게': 40, '잡티 줄이기': 55,
    '붉은기 줄이기': 40, '인식 영역 보기': true, '립 색': [190, 70, 100]
};
for (const display of [name => name, broken]) {
    const values = {Custom: 17};
    const properties = [...Object.keys(sample).reverse(), 'Custom'].map(name => ({
        displayName: display(name),
        getValue() { return values[name]; },
        setValue(value) { values[name] = value; },
        getColorValue() { return [255, ...values[name]]; },
        setColorValue(alpha, r, g, b) { values[name] = [r, g, b]; }
    }));
    properties.numItems = properties.length;
    const components = [{matchName: 'AE.KOSH Velour', properties}];
    components.numItems = components.length;
    const clip = {mediaType: 'Video', name: 'test', components};
    ctx.app = {project: {activeSequence: {getSelection: () => [clip]}}};
    const write = JSON.parse(ctx.air_set(JSON.stringify(sample)));
    assert.equal(write.changed, Object.keys(sample).length);
    assert.deepEqual(values, {...sample, Custom: 17});
    assert.deepEqual(JSON.parse(ctx.air_state()).values, values);
}
console.log('PASS 41 MacRoman names, native Korean, unknown property, slider/boolean/color read and write');
