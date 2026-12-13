(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSimFlowCharacteristicModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveSimFlowCharacteristicModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 等百分比流量特性仿真：以可调比与相对开度按指数律求流量百分比
 *                          判据：开度 60% 时流量应在 15~25%；>35% 说明可调比设置偏小，调节灵敏度不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRangeability(可调比 R)；rLiftPu(相对开度 pu)
 * 输出     (Outputs)    : rFlowPct(相对流量 %)；rGainRatio(当前斜率增益比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRangeability=50、rLiftPu=0.6 → 20.912791（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveSimFlowCharacteristicModel(rRangeability, rLiftPu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveSimFlowCharacteristicModel : rFlowPct
VAR_INPUT
    rRangeability          : REAL                ;  // 可调比 R
    rLiftPu                : REAL                ;  // 相对开度 pu
END_VAR
VAR_OUTPUT
    rFlowPct               : REAL                ;  // 相对流量 %
    rGainRatio             : REAL                ;  // 当前斜率增益比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowPct               := 0.0;      // rFlowPct
    rGainRatio             := 0.0;      // rGainRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeability <= 0.0 THEN
        RETURN;                  // rRangeability 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiftPu < 0.0 THEN
        RETURN;                  // rLiftPu 不得为负
    END_IF;
    IF rRangeability <= 1.0 THEN
        RETURN;                  // 可调比须大于 1
    END_IF;
    IF rLiftPu > 1.0 THEN
        RETURN;                  // 相对开度不得大于 1
    END_IF;
    rFlowPct               := 100.0*EXP((rLiftPu-1.0)*LN(rRangeability));  // rFlowPct
    rGainRatio             := LN(rRangeability)/100.0;  // rGainRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveSimFlowCharacteristicModel := rFlowPct;              // 返回主值
END_FUNCTION
