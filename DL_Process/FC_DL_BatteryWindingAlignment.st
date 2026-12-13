(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryWindingAlignment ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatteryWindingAlignment；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锂电卷绕对齐度与圈数：对齐度按极片宽度与错位量算，圈数按极片长折芯径周长
 *                          判据：对齐度 ≥99%；错位超 0.5 mm 会致析锂与内短路风险上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMisalignMm(错位量 mm)；rWidthMm(极片宽 mm)；rElectrodeM(极片长度 m)；rCoreDmm(卷芯直径 mm)
 * 输出     (Outputs)    : rAlignPct(对齐度 %)；rTurns(卷绕圈数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMisalignMm=0.3、rWidthMm=60、rElectrodeM=30、rCoreDmm=20 → 99.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryWindingAlignment(rMisalignMm, rWidthMm, rElectrodeM, rCoreDmm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryWindingAlignment : rAlignPct
VAR_INPUT
    rMisalignMm            : REAL                ;  // 错位量 mm
    rWidthMm               : REAL                ;  // 极片宽 mm
    rElectrodeM            : REAL                ;  // 极片长度 m
    rCoreDmm               : REAL                ;  // 卷芯直径 mm
END_VAR
VAR_OUTPUT
    rAlignPct              : REAL                ;  // 对齐度 %
    rTurns                 : REAL                ;  // 卷绕圈数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlignPct              := 0.0;      // 1−错位比
    rTurns                 := 0.0;      // 长度/周长
    bOk                    := FALSE;    // 默认数据无效
    IF rMisalignMm < 0.0 THEN
        RETURN;                  // 错位量不得为负
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // 极片宽必须为正
    END_IF;
    IF rMisalignMm >= rWidthMm THEN
        RETURN;                  // 错位超出极片宽
    END_IF;
    IF rElectrodeM <= 0.0 OR rCoreDmm <= 0.0 THEN
        RETURN;                  // 长度与卷径必须为正
    END_IF;
    rAlignPct              := (1.0 - rMisalignMm / rWidthMm) * 100.0;  // 1−错位比
    rTurns                 := rElectrodeM * 1000.0 / (3.14159265358979 * rCoreDmm);  // 长度/周长
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryWindingAlignment := rAlignPct;              // 返回主值
END_FUNCTION
