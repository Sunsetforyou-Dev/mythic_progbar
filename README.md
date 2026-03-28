# mythic_progbar

Progress Bar สำหรับ FiveM (ESX) ที่ออกแบบให้ **Lua เป็นผู้ควบคุม lifecycle** และให้ **UI แสดงผลเท่านั้น** เพื่อความปลอดภัยและเสถียรภาพมากขึ้น

## จุดเด่น
- Lua-authoritative finish: ฝั่ง Lua ตัดสินใจจบงานจากเวลา (`duration`) โดยตรง
- UI display-only: ฝั่ง UI ไม่มีสิทธิ์สั่งจบงานกลับ Lua
- รองรับหลาย progress พร้อมกันในเวลาเดียวกัน
- รองรับ animation, prop, และการ disable controls ระหว่างรัน
- มีระบบยกเลิกงาน (cancel) และ callback ส่งผลลัพธ์ `wasCancelled`

## Requirements / Dependencies
- FiveM (fx_version: `cerulean`, game: `gta5`)
- `es_extended` (ใช้งานผ่าน `exports.es_extended:getSharedObject()`)
- NUI files:
  - `html/code.html`
  - `html/code.css`
  - `html/code.js`
- รูปภาพไอเทม (ถ้าต้องการแสดงรูปเฉพาะไอเทม):
  - ค่าเริ่มต้น: `nui://nc_inventory/html/img/assets/logo.png`
  - ไอเทม: `nui://nc_inventory/html/img/items/<image>.png`

## การติดตั้ง
1. วางโฟลเดอร์ resource ไว้ใน `resources/[Play]/mythic_progbar`
2. ตรวจสอบ `fxmanifest.lua` ให้ชี้ไฟล์ครบ
3. เพิ่มใน `server.cfg`:

```cfg
ensure mythic_progbar
```

## API หลัก

### 1) Export
```lua
exports['mythic_progbar']:Progress(action, finish)
```

- `action` (table): ค่าตั้งต้นและรายละเอียดดูหัวข้อ Action Schema
- `finish` (function | nil): callback เมื่อจบงาน
  - รูปแบบ: `function(wasCancelled)` โดย `wasCancelled` เป็น boolean

> `duration` ใช้หน่วย **มิลลิวินาที**

### 2) Client Event: progress
```lua
TriggerEvent('mythic_progbar:client:progress', action, finish)
```

### 3) Client Event: cancel
```lua
TriggerEvent('mythic_progbar:client:cancel')
```

พฤติกรรมปัจจุบันของ `cancel` คือ **ยกเลิกทุก progress ที่กำลัง active อยู่ (cancel all active progress)**

## Action Schema

| Field | Type | Default | คำอธิบาย |
|---|---|---|---|
| `name` | string | `""` | ชื่อ action (ใช้ฝั่ง business logic ถ้าต้องการ) |
| `duration` | number | `0` | ระยะเวลาเป็นมิลลิวินาที |
| `image` | string | `""` | ชื่อรูปไอเทม (ไม่ต้องใส่ `.png`) |
| `label` | string | `""` | label สำรองสำหรับระบบภายนอก |
| `useWhileDead` | boolean | `false` | อนุญาตให้เริ่ม progress ตอนตาย |
| `canCancel` | boolean | `true` | อนุญาตยกเลิกด้วยปุ่ม X (`INPUT_VEH_DUCK`, control 73) |
| `controlDisables` | table | ดูด้านล่าง | ตั้งค่าการล็อก control |
| `animation` | table \| nil | `nil` | ตั้งค่า animation/scenario/propTask |
| `prop` | table \| nil | `nil` | ตั้งค่า object ที่จะถือ/แนบกับตัวละคร |

### controlDisables

| Field | Type | Default |
|---|---|---|
| `disableMovement` | boolean | `false` |
| `disableCarMovement` | boolean | `false` |
| `disableMouse` | boolean | `false` |
| `disableCombat` | boolean | `false` |

### animation (optional)

| Field | Type | Default | หมายเหตุ |
|---|---|---|---|
| `task` | string \| nil | `nil` | ใช้ scenario โดย `TaskStartScenarioInPlace` |
| `animDict` | string \| nil | `nil` | ใช้คู่กับ `anim` |
| `anim` | string \| nil | `nil` | ใช้คู่กับ `animDict` |
| `flags` | number \| nil | `nil` | ถ้าไม่ส่งและใช้ anim จะ fallback เป็น `1` |
| `propTask` | string \| nil | `nil` | ชื่อ object hash สำหรับ cleanup เพิ่มเติม |

### prop (optional)

| Field | Type | Default | หมายเหตุ |
|---|---|---|---|
| `model` | string \| number | - | model ของ object ที่ต้องการ spawn |
| `bone` | number \| nil | `60309` | ถ้าไม่ส่งจะใช้ default ตอน attach |
| `coords` | table \| nil | `{x=0.0,y=0.0,z=0.0}` | offset ตอน attach |
| `rotation` | table \| nil | `{x=0.0,y=0.0,z=0.0}` | rotation ตอน attach |

## ตัวอย่างการใช้งาน

### 1) Basic Progress
```lua
exports['mythic_progbar']:Progress({
    name = "basic_action",
    duration = 5000,
    image = "water",
    canCancel = true,
    useWhileDead = false
}, function(wasCancelled)
    if wasCancelled then
        print("ยกเลิกการทำงาน")
    else
        print("ทำงานเสร็จแล้ว")
    end
end)
```

### 2) Progress + Animation
```lua
exports['mythic_progbar']:Progress({
    name = "repair_action",
    duration = 8000,
    image = "repairkit",
    canCancel = true,
    controlDisables = {
        disableMovement = true,
        disableCombat = true
    },
    animation = {
        animDict = "mini@repair",
        anim = "fixing_a_ped",
        flags = 1
    }
}, function(wasCancelled)
    if not wasCancelled then
        print("ซ่อมเสร็จเรียบร้อย")
    end
end)
```

### 3) Progress + Prop + Control Disable
```lua
exports['mythic_progbar']:Progress({
    name = "drink_action",
    duration = 4000,
    image = "cola",
    canCancel = true,
    controlDisables = {
        disableMovement = true,
        disableMouse = false,
        disableCombat = true
    },
    animation = {
        animDict = "mp_player_intdrink",
        anim = "loop_bottle",
        flags = 49
    },
    prop = {
        model = "prop_ecola_can",
        bone = 57005,
        coords = { x = 0.12, y = 0.02, z = -0.02 },
        rotation = { x = -85.0, y = 175.0, z = 0.0 }
    }
}, function(wasCancelled)
    if wasCancelled then
        print("ยกเลิกการดื่ม")
    else
        print("ดื่มเสร็จแล้ว")
    end
end)
```

## Lifecycle (โครงสร้างใหม่)
1. โค้ดฝั่ง client เรียก `Progress(action, finish)`
2. Lua สร้าง state ของงาน (`startTime`, `endTime`) และส่ง NUI `target = "show"`
3. ระหว่างรัน Lua จะ:
   - เช็กการกดปุ่มยกเลิก
   - เช็ก timeout จาก `GetGameTimer() >= endTime`
   - จัดการ animation/prop/control lock
4. เมื่อจบหรือยกเลิก Lua เรียก finalize:
   - cleanup animation/prop
   - ส่ง NUI `target = "hide"`
   - เรียก callback `finish(wasCancelled)`
   - ลบ state ของงาน

> ไม่มี `actionFinish` callback จาก UI อีกต่อไป

## Security Notes / ข้อควรระวัง
- UI ไม่มีสิทธิ์ตัดสินใจจบงาน ลดพื้นผิวโจมตีจากการปลอม NUI callback
- โค้ดใช้ finalize แบบ idempotent เพื่อกัน cleanup ซ้ำจาก race condition
- `cancel` ตอนนี้เป็น cancel-all ควรเรียกใช้ด้วยความระมัดระวัง
- ถ้า resource `nc_inventory` หรือ path รูปไม่ถูกต้อง:
  - Lua จะ fallback ไปโลโก้ default เมื่อ `image` ว่าง
  - UI มี fallback ภาพโลโก้เมื่อโหลดรูปไม่สำเร็จ

## Troubleshooting

### Progress ไม่ขึ้น
- ตรวจว่า `ensure mythic_progbar` แล้ว
- ตรวจว่าไฟล์ `ui_page` และ `files` ใน `fxmanifest.lua` ครบ
- ตรวจ F8/client console ว่ามี error JavaScript หรือไม่

### รูปไม่ขึ้น / รูปแตก
- ตรวจ path `nc_inventory`:
  - `nui://nc_inventory/html/img/assets/logo.png`
  - `nui://nc_inventory/html/img/items/<image>.png`
- ตรวจชื่อ `image` ว่าตรงไฟล์จริงและไม่ต้องใส่ `.png`

### Animation หรือ prop ค้าง
- ตรวจว่า action ส่ง `animation`/`prop` format ถูกต้อง
- ตรวจว่า model/anim dict มีอยู่จริงในเกม
- เรียก `TriggerEvent('mythic_progbar:client:cancel')` เพื่อล้างงาน active ทั้งหมด

### Callback ไม่ถูกเรียก
- callback จะถูกเรียกจาก Lua ตอน finalize เท่านั้น
- ถ้า `useWhileDead = false` และผู้เล่นตาย จะไม่เริ่มงาน

## Smoke Test Checklist
- เริ่ม resource ได้โดยไม่มี error
- เรียก basic progress แล้วเห็น UI แสดงและหายเองตามเวลา
- ยกเลิกระหว่างรันแล้ว callback ได้ `wasCancelled = true`
- รันหลาย progress พร้อมกันแล้วแต่ละรายการจบ/หายได้ถูกต้อง
- ไม่พบการอ้าง `actionFinish` หรือการส่ง NUI callback จาก UI ไป Lua

## Changelog (Security Update)
- เปลี่ยนเป็น Lua-authoritative finish (ไม่พึ่ง UI callback)
- ลบ `RegisterNUICallback("actionFinish")`
- ปรับ UI เป็น display-only (`show`/`hide`)
- เพิ่ม hardening:
  - merge default action อย่างปลอดภัย
  - cleanup guard
  - finalize แบบ idempotent
  - ป้องกัน interval ค้างฝั่ง UI
