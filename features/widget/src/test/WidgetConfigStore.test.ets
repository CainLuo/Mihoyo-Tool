import { describe, it, expect } from '@ohos/hypium';
import { WidgetConfig, WidgetSize } from '../main/ets/model/WidgetConfigModels';
import { decodeWidgetConfig, removeSlotsForAccount } from '../main/ets/model/service/WidgetConfigStore';
import { WidgetSlotRef } from '../main/ets/model/WidgetDataStoreModels';

function makeSlot(accountId: string, roleId: string): WidgetSlotRef {
  const slot = new WidgetSlotRef();
  slot.accountId = accountId;
  slot.gameId = 'genshin';
  slot.roleId = roleId;
  return slot;
}

export default function widgetConfigStoreTest() {
  describe('WidgetConfigStore.removeSlotsForAccount', () => {

    it('删除该账号全部 slot 并返回数量', 0, () => {
      const config = new WidgetConfig();
      config.slots = [makeSlot('acc1', 'r1'), makeSlot('acc1', 'r2'), makeSlot('acc2', 'r3')];
      const removed = removeSlotsForAccount(config, 'acc1');
      expect(removed).assertEqual(2);
      expect(config.slots.length).assertEqual(1);
      expect(config.slots[0].accountId).assertEqual('acc2');
    });

    it('没有该账号时返回 0 且不改动', 0, () => {
      const config = new WidgetConfig();
      config.slots = [makeSlot('acc2', 'r3')];
      expect(removeSlotsForAccount(config, 'acc1')).assertEqual(0);
      expect(config.slots.length).assertEqual(1);
    });

    it('账号匹配精确，不做前缀匹配', 0, () => {
      const config = new WidgetConfig();
      config.slots = [makeSlot('acc1', 'r1'), makeSlot('acc12', 'r2')];
      expect(removeSlotsForAccount(config, 'acc1')).assertEqual(1);
      expect(config.slots[0].accountId).assertEqual('acc12');
    });

    it('空账号不删除任何 slot', 0, () => {
      const config = new WidgetConfig();
      config.slots = [makeSlot('acc1', 'r1')];
      expect(removeSlotsForAccount(config, '')).assertEqual(0);
      expect(config.slots.length).assertEqual(1);
    });

  });

  describe('WidgetConfigStore.decodeWidgetConfig', () => {

    it('合法配置可解析', 0, () => {
      const config = new WidgetConfig();
      config.formId = 'form_1';
      config.formName = 'widget_2x2';
      config.size = WidgetSize.SIZE_2X2;
      const slot = new WidgetSlotRef();
      slot.accountId = 'acc1';
      slot.gameId = 'genshin';
      slot.roleId = 'role1';
      config.slots.push(slot);

      const decoded = decodeWidgetConfig(config.toJson());
      expect(decoded !== null).assertTrue();
      if (decoded !== null) {
        expect(decoded.formId).assertEqual('form_1');
        expect(decoded.formName).assertEqual('widget_2x2');
        expect(decoded.size).assertEqual(WidgetSize.SIZE_2X2);
        expect(decoded.slots.length).assertEqual(1);
      }
    });

    it('空串返回 null', 0, () => {
      expect(decodeWidgetConfig('')).assertNull();
    });

    it('非法 JSON 返回 null', 0, () => {
      expect(decodeWidgetConfig('{')).assertNull();
      expect(decodeWidgetConfig('not-json')).assertNull();
    });

    it('缺少 formId 返回 null', 0, () => {
      expect(decodeWidgetConfig('{"formName":"widget_2x2","size":"2x2","slots":[]}')).assertNull();
    });

    it('空 slots 的合法配置仍可解析', 0, () => {
      const decoded = decodeWidgetConfig('{"formId":"form_2","formName":"widget_1x2","size":"1x2","slots":[]}');
      expect(decoded !== null).assertTrue();
      if (decoded !== null) {
        expect(decoded.formId).assertEqual('form_2');
        expect(decoded.slots.length).assertEqual(0);
      }
    });

  });
}
