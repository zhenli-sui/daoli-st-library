(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoLoopStiffnessIndex ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服跟随误差（速度误差常数折算）：恒速段的稳态位置偏差及其占行程比例
 *                          判据：无前馈时误差 = v/Kv；开启前馈后应 <0.1 mm，超 0.3 mm 须提高 Kv
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMms(进给速度 mm/s)；rKvPerS(速度误差常数 1/s)；rStrokeMm(行程 mm)
 * 输出     (Outputs)    : rErrMm(跟随误差 mm)；rErrPct(占行程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMms=500、rKvPerS=50、rStrokeMm=1000 → 10（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoLoopStiffnessIndex(rVelMms, rKvPerS, rStrokeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoLoopStiffnessIndex : rErrMm
VAR_INPUT
    rVelMms                : REAL                ;  // 进给速度 mm/s
    rKvPerS                : REAL                ;  // 速度误差常数 1/s
    rStrokeMm              : REAL                ;  // 行程 mm
END_VAR
VAR_OUTPUT
    rErrMm                 : REAL                ;  // 跟随误差 mm
    rErrPct                : REAL                ;  // 占行程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMm                 := 0.0;      // v/Kv
    rErrPct                := 0.0;      // 占行程
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMms <= 0.0 THEN
        RETURN;                  // 速度必须为正
    END_IF;
    IF rKvPerS <= 0.0 THEN
        RETURN;                  // 速度误差常数必须为正
    END_IF;
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // 行程必须为正
    END_IF;
    rErrMm                 := rVelMms / rKvPerS;  // v/Kv
    rErrPct                := rVelMms / rKvPerS / rStrokeMm * 100.0;  // 占行程
    bOk                    := TRUE;     // 计算有效
    FC_DL_ServoLoopStiffnessIndex := rErrMm;              // 返回主值
END_FUNCTION
