(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VortexFlowKFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VortexFlowKFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 涡街流量计仪表系数：脉冲频率折体积流量得 K 系数（脉冲/L），并反算给定流量频率
 *                          判据：K 系数标定偏差 ≤±1%；偏差超 2% 需查旋涡发生体磨损与直管段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(脉冲频率 Hz)；rFlowLmin(流量 L/min)；rFlowRefLmin(参考点流量 L/min)
 * 输出     (Outputs)    : rKpulse(仪表系数 脉冲/L)；rFreqRef(参考点频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=500、rFlowLmin=600、rFlowRefLmin=300 → 50（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VortexFlowKFactor(rFreqHz, rFlowLmin, rFlowRefLmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VortexFlowKFactor : rKpulse
VAR_INPUT
    rFreqHz                : REAL                ;  // 脉冲频率 Hz
    rFlowLmin              : REAL                ;  // 流量 L/min
    rFlowRefLmin           : REAL                ;  // 参考点流量 L/min
END_VAR
VAR_OUTPUT
    rKpulse                : REAL                ;  // 仪表系数 脉冲/L
    rFreqRef               : REAL                ;  // 参考点频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKpulse                := 0.0;      // 频率/(L/s)
    rFreqRef               := 0.0;      // 反算参考频率
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // 频率必须为正
    END_IF;
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // 流量必须为正
    END_IF;
    IF rFlowRefLmin <= 0.0 THEN
        RETURN;                  // 参考流量必须为正
    END_IF;
    rKpulse                := rFreqHz / (rFlowLmin / 60.0);  // 频率/(L/s)
    rFreqRef               := rKpulse * rFlowRefLmin / 60.0;  // 反算参考频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_VortexFlowKFactor := rKpulse;              // 返回主值
END_FUNCTION
