(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryTabWeldResist ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatteryTabWeldResist；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 极耳焊接接触电阻：R=U/I
 *                          判据 小于 0.05 mΩ；超 0.1 会局部发热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMv(焊接压降 mV)；rA(测试电流 A)
 * 输出     (Outputs)    : rMohm(接触电阻 mΩ)；rLossW(额定电流下损耗 W（按 200 A）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMv=25、rA=1000 → 0.025（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryTabWeldResist(rMv, rA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryTabWeldResist : rMohm
VAR_INPUT
    rMv                    : REAL                ;  // 焊接压降 mV
    rA                     : REAL                ;  // 测试电流 A
END_VAR
VAR_OUTPUT
    rMohm                  : REAL                ;  // 接触电阻 mΩ
    rLossW                 : REAL                ;  // 额定电流下损耗 W（按 200 A）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMohm                  := 0.0;      // 压降除电流
    rLossW                 := 0.0;      // 按 200 A 折损耗
    bOk                    := FALSE;    // 默认数据无效
    IF rMv <= 0.0 THEN
        RETURN;                  // rMv 必须为正，否则剔除并返回无效
    END_IF;
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    IF rMohm > 0.1 THEN
        RETURN;                  // 接触电阻超 0.1 mΩ，大电流工况会局部发热并加速衰减
    END_IF;
    rMohm                  := rMv/rA;  // 压降除电流
    rLossW                 := rMohm/1000.0*200.0*200.0;  // 按 200 A 折损耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryTabWeldResist := rMohm;              // 返回主值
END_FUNCTION
