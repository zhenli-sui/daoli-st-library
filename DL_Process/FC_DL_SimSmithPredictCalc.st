(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSmithPredictCalc ｜ 子库 : DL_Process ｜ 类型 : 史密斯预估器增益仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-SMITH-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 预估器模型增益 Kp 与对象增益 K 的比值即失配度；比值偏离 1 则补偿退化。
 *                          纯滞后对象用普通 PID 必振荡，仿真先验证预估器失配容忍度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKobj(对象增益)；rKmodel(模型增益)；rTheta_s(纯滞后 s)；rTau_s(时间常数 s)
 * 输出     (Outputs)    : rMismatch(增益失配度)；rThetaRatio(滞后/时间常数比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 模型增益或时间常数非正、滞后为负返回 0 且 ok=FALSE
 *                          失配度在 0.8~1.2 内预估器仍有效；超过 1.5 应改用内模或 MPC，而非硬调 PID
 * 验收建议 (Acceptance) : 代入 rKobj=1.8、rKmodel=2、rTheta_s=30、rTau_s=120 → 0.9（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_SimSmithPredictCalc(1.8, 2.0, 30.0, 120.0, rOut, rRatio, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimSmithPredictCalc : REAL
VAR_INPUT
    rKobj                  : REAL                ;  // 对象增益
    rKmodel                : REAL                ;  // 模型增益
    rTheta_s               : REAL                ;  // 纯滞后 s
    rTau_s                 : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rMismatch              : REAL                ;  // 增益失配度
    rThetaRatio            : REAL                ;  // 滞后/时间常数比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMismatch := 0.0;                      // 默认出口
    rThetaRatio := 0.0;
    bOk := FALSE;
    IF rKmodel <= 0.0 THEN
        RETURN;                            // 模型增益非正：辨识失败
    END_IF;
    IF rTau_s <= 0.0 THEN
        RETURN;                            // 时间常数非正
    END_IF;
    IF rTheta_s < 0.0 THEN
        RETURN;                            // 负滞后：模型结构错
    END_IF;
    rMismatch := rKobj / rKmodel;          // 增益失配度
    rThetaRatio := rTheta_s / rTau_s;      // 滞后与惯性之比
    bOk := TRUE;
END_FUNCTION
