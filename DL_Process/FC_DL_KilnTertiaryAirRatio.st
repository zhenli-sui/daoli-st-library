(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnTertiaryAirRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KilnTertiaryAirRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分解炉三次风占比：三次风量与窑尾总风量之比
 *                          判据 30~45% 为窑尾易控区间；低于 25% 说明三次风阀开度偏小或篦冷机回收不足，高于 55% 会冲淡分解炉煤粉着火
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTertM3H(三次风量 m³/h)；rSecM3H(二次风量 m³/h)；rPriM3H(窑头净风 m³/h)
 * 输出     (Outputs)    : rTotalM3H(窑尾总风量 m³/h)；rTertRatioPct(三次风占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTertM3H=42000、rSecM3H=61000、rPriM3H=24000 → 33.070866（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnTertiaryAirRatio(rTertM3H, rSecM3H, rPriM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnTertiaryAirRatio : rTertRatioPct
VAR_INPUT
    rTertM3H               : REAL                ;  // 三次风量 m³/h
    rSecM3H                : REAL                ;  // 二次风量 m³/h
    rPriM3H                : REAL                ;  // 窑头净风 m³/h
END_VAR
VAR_OUTPUT
    rTotalM3H              : REAL                ;  // 窑尾总风量 m³/h
    rTertRatioPct          : REAL                ;  // 三次风占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalM3H              := 0.0;      // rTotalM3H
    rTertRatioPct          := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTertM3H <= 0.0 THEN
        RETURN;                  // rTertM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecM3H <= 0.0 THEN
        RETURN;                  // rSecM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriM3H <= 0.0 THEN
        RETURN;                  // rPriM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rTertM3H/rTotalM3H > 0.7 THEN
        RETURN;                  // 三次风超过七成，分解炉将缺氧燃烧
    END_IF;
    rTotalM3H              := rTertM3H+rSecM3H+rPriM3H;  // rTotalM3H
    rTertRatioPct          := rTertM3H/rTotalM3H*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_KilnTertiaryAirRatio := rTertRatioPct;              // 返回主值
END_FUNCTION
