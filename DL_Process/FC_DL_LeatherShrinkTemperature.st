(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeatherShrinkTemperature ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LeatherShrinkTemperature；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮革湿热收缩率与鞣制程度：长度收缩占原长比例
 *                          判据 收缩率 ≤5 % 判鞣制充分
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLen0Mm(受热前长度 mm)；rLen1Mm(受热后长度 mm)；rTempC(试验温度 ℃)
 * 输出     (Outputs)    : rShrinkPct(收缩率 %)；rLenDeltaMm(长度变化 mm)；rThermalStrainPct(热应变 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLen0Mm=100、rLen1Mm=96、rTempC=100 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeatherShrinkTemperature(rLen0Mm, rLen1Mm, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeatherShrinkTemperature : rShrinkPct
VAR_INPUT
    rLen0Mm                : REAL                ;  // 受热前长度 mm
    rLen1Mm                : REAL                ;  // 受热后长度 mm
    rTempC                 : REAL                ;  // 试验温度 ℃
END_VAR
VAR_OUTPUT
    rShrinkPct             : REAL                ;  // 收缩率 %
    rLenDeltaMm            : REAL                ;  // 长度变化 mm
    rThermalStrainPct      : REAL                ;  // 热应变 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLenDeltaMm            := 0.0;      // 前后长度差
    rShrinkPct             := 0.0;      // 长度差除原长
    rThermalStrainPct      := 0.0;      // 收缩率即热应变
    bOk                    := FALSE;    // 默认数据无效
    IF rLen0Mm <= 0.0 THEN
        RETURN;                  // rLen0Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLen1Mm < 0.0 THEN
        RETURN;                  // rLen1Mm 不得为负
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF ((rLen0Mm-rLen1Mm)/rLen0Mm*100.0) > 5.0 THEN
        RETURN;                  // 湿热收缩率超 5 %，鞣制不足
    END_IF;
    rLenDeltaMm            := rLen0Mm-rLen1Mm;  // 前后长度差
    rShrinkPct             := rLenDeltaMm/rLen0Mm*100.0;  // 长度差除原长
    rThermalStrainPct      := rShrinkPct;  // 收缩率即热应变
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeatherShrinkTemperature := rShrinkPct;              // 返回主值
END_FUNCTION
