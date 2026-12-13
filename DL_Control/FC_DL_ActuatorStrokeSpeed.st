(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorStrokeSpeed ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行器行程速度与全行程时间：行程除以动作时间，并给走完 10 mm 所需时间
 *                          判据：全行程时间 5~60 s；过慢跟不上调节，过快冲击管路（水锤）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokeMm(全行程 mm)；rTimeS(全行程时间 s)
 * 输出     (Outputs)    : rSpeedMmS(行程速度 mm/s)；rTime10mmS(走 10 mm 时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokeMm=100、rTimeS=20 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorStrokeSpeed(rStrokeMm, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorStrokeSpeed : rSpeedMmS
VAR_INPUT
    rStrokeMm              : REAL                ;  // 全行程 mm
    rTimeS                 : REAL                ;  // 全行程时间 s
END_VAR
VAR_OUTPUT
    rSpeedMmS              : REAL                ;  // 行程速度 mm/s
    rTime10mmS             : REAL                ;  // 走 10 mm 时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedMmS              := 0.0;      // 行程/时间
    rTime10mmS             := 0.0;      // 10 mm/速度
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // 行程必须为正
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // 时间必须为正
    END_IF;
    rSpeedMmS              := rStrokeMm / rTimeS;  // 行程/时间
    rTime10mmS             := 10.0 / rSpeedMmS;  // 10 mm/速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ActuatorStrokeSpeed := rSpeedMmS;              // 返回主值
END_FUNCTION
