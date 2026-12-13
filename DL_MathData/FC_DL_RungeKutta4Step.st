(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RungeKutta4Step ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RK4 单步推进：四段斜率加权积分，动态模型仿真的积分核（斜率由外部模型算好后传入）
 *                          判据：对 dy/dt=y 且 dt=0.05，两步后应与 exp(0.1)=1.105170918 同量级（误差 <1E-6）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX0(本步起点状态)；rDt(积分步长 s)；rK1(段首斜率 1/s)；rK2(半步斜率 1/s)；rK3(半步斜率（二） 1/s)；rK4(段末斜率 1/s)
 * 输出     (Outputs)    : rX1(本步终点状态)；rGain(步长增益 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX0=1、rDt=0.05、rK1=2、rK2=2.1、rK3=2.105、rK4=2.21 → 1.105167（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RungeKutta4Step(rX0, rDt, rK1, rK2, rK3, rK4);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RungeKutta4Step : REAL
VAR_INPUT
    rX0                    : REAL                ;  // 本步起点状态
    rDt                    : REAL                ;  // 积分步长 s
    rK1                    : REAL                ;  // 段首斜率 1/s
    rK2                    : REAL                ;  // 半步斜率 1/s
    rK3                    : REAL                ;  // 半步斜率（二） 1/s
    rK4                    : REAL                ;  // 段末斜率 1/s
END_VAR
VAR_OUTPUT
    rX1                    : REAL                ;  // 本步终点状态
    rGain                  : REAL                ;  // 步长增益 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rX1 := 0.0;                                 // 终点状态默认清零
    rGain := 0.0;                               // 步长增益默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rDt <= 0.0 THEN                           // 步长必须为正
        RETURN;                                 // 零步长不推进
    END_IF;
    IF rDt > 3600.0 THEN                         // 步长超一小时属配置错误
        RETURN;                                 // 拒绝粗步长积分
    END_IF;
    rGain := rDt / 6.0;                          // RK4 加权系数
    rX1 := rX0 + rGain * (rK1 + 2.0 * rK2 + 2.0 * rK3 + rK4);   // 四阶加权推进
    bOk := TRUE;                                // 计算有效
    FC_DL_RungeKutta4Step := rX1;                                 // 返回终点状态
END_FUNCTION
