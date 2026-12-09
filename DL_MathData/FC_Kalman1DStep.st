(*==============================================================================
 * 组件名称 (Component)  : FC_Kalman1DStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   标量一维卡尔曼滤波单步更新；件内回写估计值与误差协方差。分母趋零时保持原估计（防除零）。Q/R 由调用方按工况整定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rMeas          : REAL                   本周期测量值
//   rEst           : REAL                   状态估计（件内更新）
//   rErrCov        : REAL                   误差协方差（件内更新）
//   rProcessNoiseQ : REAL                   过程噪声方差 Q
//   rMeasNoiseR    : REAL                   测量噪声方差 R
// 计算口径 / formula: P'=P+Q; K=P'/(P'+R); x=x+K*(z-x); P=(1-K)*P'
// 调用示例 / usage:
//   REAL := FC_Kalman1DStep(1.0, rEst, rErrCov, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_Kalman1DStep : REAL
VAR_INPUT
    rMeas : REAL;   // 本周期测量值
    rProcessNoiseQ : REAL;   // 过程噪声方差 Q
    rMeasNoiseR : REAL;   // 测量噪声方差 R
END_VAR
VAR_IN_OUT
    rEst : REAL;   // 状态估计（件内更新）
    rErrCov : REAL;   // 误差协方差（件内更新）
END_VAR
VAR
    rP : REAL;
    rK : REAL;
END_VAR
    rP := rErrCov + rProcessNoiseQ;
    IF (rP + rMeasNoiseR) < 1.0E-12 THEN
        FC_Kalman1DStep := rEst;
    ELSE
        rK := rP / (rP + rMeasNoiseR);
        rEst := rEst + rK * (rMeas - rEst);
        rErrCov := (1.0 - rK) * rP;
        FC_Kalman1DStep := rEst;
    END_IF;
END_FUNCTION
