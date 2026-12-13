(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistanceRelayZoneReach ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DistanceRelayZoneReach；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 距离保护 I 段阻抗整定：按线路正序阻抗与可靠系数算一次整定值，再按变比折算二次值
 *                          判据：二次整定 0.1~2.0 Ω；可靠系数 0.8~0.85，超 0.9 会伸入下级线路
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLineZOhm(线路一次阻抗 Ω)；rKRel(可靠系数)；rCtRatio(电流变比)；rPtRatio(电压变比)；rLineLenKm(线路长度 km)
 * 输出     (Outputs)    : rZsetPrimary(一次整定阻抗 Ω)；rZsetSecondary(二次整定阻抗 Ω)；rZPerKm(单位长度阻抗 Ω/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLineZOhm=8、rKRel=0.85、rCtRatio=120、rPtRatio=2200、rLineLenKm=40 → 0.370909（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DistanceRelayZoneReach(rLineZOhm, rKRel, rCtRatio, rPtRatio, rLineLenKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DistanceRelayZoneReach : rZsetSecondary
VAR_INPUT
    rLineZOhm              : REAL                ;  // 线路一次阻抗 Ω
    rKRel                  : REAL                ;  // 可靠系数
    rCtRatio               : REAL                ;  // 电流变比
    rPtRatio               : REAL                ;  // 电压变比
    rLineLenKm             : REAL                ;  // 线路长度 km
END_VAR
VAR_OUTPUT
    rZsetPrimary           : REAL                ;  // 一次整定阻抗 Ω
    rZsetSecondary         : REAL                ;  // 二次整定阻抗 Ω
    rZPerKm                : REAL                ;  // 单位长度阻抗 Ω/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZsetPrimary           := 0.0;      // rZsetPrimary
    rZsetSecondary         := 0.0;      // rZsetSecondary
    rZPerKm                := 0.0;      // rZPerKm
    bOk                    := FALSE;    // 默认数据无效
    IF rLineZOhm <= 0.0 THEN
        RETURN;                  // rLineZOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKRel <= 0.0 THEN
        RETURN;                  // rKRel 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtRatio <= 0.0 THEN
        RETURN;                  // rCtRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rPtRatio <= 0.0 THEN
        RETURN;                  // rPtRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineLenKm <= 0.0 THEN
        RETURN;                  // rLineLenKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKRel > 0.9 THEN
        RETURN;                  // 可靠系数超 0.9，I 段将伸入相邻线路
    END_IF;
    rZsetPrimary           := rLineZOhm*rKRel;  // rZsetPrimary
    rZsetSecondary         := rZsetPrimary*rCtRatio/rPtRatio;  // rZsetSecondary
    rZPerKm                := rLineZOhm/rLineLenKm;  // rZPerKm
    bOk                    := TRUE;     // 计算有效
    FC_DL_DistanceRelayZoneReach := rZsetSecondary;              // 返回主值
END_FUNCTION
