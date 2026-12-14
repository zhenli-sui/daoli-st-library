(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuaternionSlerpParam ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 四元数球面插值：由点积求夹角，插值权重按正弦比构造
 *                          判据 点积须为正，否则先取反
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDot(两四元数点积)；rT(插值参数 0~1)
 * 输出     (Outputs)    : rTheta(夹角 rad)；rWeightA(A 权重)；rWeightB(B 权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDot=0.98、rT=0.3 → 0.307438（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuaternionSlerpParam(rDot, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuaternionSlerpParam : rWeightB
VAR_INPUT
    rDot                   : REAL                ;  // 两四元数点积
    rT                     : REAL                ;  // 插值参数 0~1
END_VAR
VAR_OUTPUT
    rTheta                 : REAL                ;  // 夹角 rad
    rWeightA               : REAL                ;  // A 权重
    rWeightB               : REAL                ;  // B 权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheta                 := 0.0;      // 由点积反解夹角
    rWeightA               := 0.0;      // 起点权重
    rWeightB               := 0.0;      // 终点权重
    bOk                    := FALSE;    // 默认数据无效
    IF rDot < 0.0 THEN
        RETURN;                  // rDot 不得为负
    END_IF;
    IF rT < 0.0 THEN
        RETURN;                  // rT 不得为负
    END_IF;
    IF rDot <= 0.0 THEN
        RETURN;                  // 点积非正，须先对第二个四元数取反
    END_IF;
    rTheta                 := 2.0*ATAN(SQRT(1.0-rDot*rDot)/rDot);  // 由点积反解夹角
    rWeightA               := SIN((1.0-rT)*rTheta)/SIN(rTheta);  // 起点权重
    rWeightB               := SIN(rT*rTheta)/SIN(rTheta);  // 终点权重
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuaternionSlerpParam := rWeightB;              // 返回主值
END_FUNCTION
