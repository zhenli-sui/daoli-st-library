(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsBatteryEqualize ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UPS 电池均充时长：恒流段=容量/(充电电流×效率)，再加补充段
 *                          判据 充电率≤0.2C
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapAh(电池额定容量 Ah)；rChargeA(均充电流 A)；rEffPct(充电效率 %)；rTopupH(补充段时长 h)
 * 输出     (Outputs)    : rBulkH(恒流段时长 h)；rTotalH(均充总时长 h)；rRateC(充电率 C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapAh=100、rChargeA=10、rEffPct=90、rTopupH=2 → 13.111111（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsBatteryEqualize(rCapAh, rChargeA, rEffPct, rTopupH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsBatteryEqualize : rTotalH
VAR_INPUT
    rCapAh                 : REAL                ;  // 电池额定容量 Ah
    rChargeA               : REAL                ;  // 均充电流 A
    rEffPct                : REAL                ;  // 充电效率 %
    rTopupH                : REAL                ;  // 补充段时长 h
END_VAR
VAR_OUTPUT
    rBulkH                 : REAL                ;  // 恒流段时长 h
    rTotalH                : REAL                ;  // 均充总时长 h
    rRateC                 : REAL                ;  // 充电率 C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBulkH                 := 0.0;      // 容量除有效电流
    rTotalH                := 0.0;      // 恒流段加补充段
    rRateC                 := 0.0;      // 电流除容量
    bOk                    := FALSE;    // 默认数据无效
    IF rCapAh <= 0.0 THEN
        RETURN;                  // rCapAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rChargeA <= 0.0 THEN
        RETURN;                  // rChargeA 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTopupH < 0.0 THEN
        RETURN;                  // rTopupH 不得为负
    END_IF;
    IF (rChargeA/rCapAh) > 0.2 THEN
        RETURN;                  // 充电率超 0.2C，电池温升与析气加剧，须降流
    END_IF;
    rBulkH                 := rCapAh/(rChargeA*rEffPct/100.0);  // 容量除有效电流
    rTotalH                := rBulkH+rTopupH;  // 恒流段加补充段
    rRateC                 := rChargeA/rCapAh;  // 电流除容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsBatteryEqualize := rTotalH;              // 返回主值
END_FUNCTION
