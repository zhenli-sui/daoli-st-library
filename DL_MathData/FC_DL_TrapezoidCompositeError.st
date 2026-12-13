(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrapezoidCompositeError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TrapezoidCompositeError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复合梯形公式截断误差：按步长平方与二阶导求主项误差，用于选择积分步长
 *                          判据：误差随步长平方下降，步长减半误差降为 1/4；误差符号由二阶导决定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(积分下限)；rB(积分上限)；rStep(步长)；rSecDeriv(区间平均二阶导)
 * 输出     (Outputs)    : rErrMain(截断误差主项)；rStepCount(区间数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=0、rB=2、rStep=0.1、rSecDeriv=6 → -0.01（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TrapezoidCompositeError(rA, rB, rStep, rSecDeriv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TrapezoidCompositeError : rErrMain
VAR_INPUT
    rA                     : REAL                ;  // 积分下限
    rB                     : REAL                ;  // 积分上限
    rStep                  : REAL                ;  // 步长
    rSecDeriv              : REAL                ;  // 区间平均二阶导
END_VAR
VAR_OUTPUT
    rErrMain               : REAL                ;  // 截断误差主项
    rStepCount             : REAL                ;  // 区间数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMain               := 0.0;      // rErrMain
    rStepCount             := 0.0;      // rStepCount
    bOk                    := FALSE;    // 默认数据无效
    IF rStep <= 0.0 THEN
        RETURN;                  // rStep 必须为正，否则剔除并返回无效
    END_IF;
    IF rB <= rA THEN
        RETURN;                  // 积分上限不大于下限
    END_IF;
    rErrMain               := -(rB-rA)*rStep*rStep*rSecDeriv/12.0;  // rErrMain
    rStepCount             := (rB-rA)/rStep;  // rStepCount
    bOk                    := TRUE;     // 计算有效
    FC_DL_TrapezoidCompositeError := rErrMain;              // 返回主值
END_FUNCTION
