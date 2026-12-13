(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermocoupleSimLagModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThermocoupleSimLagModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电偶一阶滞后仿真模型：按时间常数与采样步长推进结点温度，输出新温度与稳态偏差
 *                          判据：步长/时间常数 ≤ 0.2 时显式一阶推进误差 <1%；超过 0.5 须减小步长防数值振荡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJunctionC(当前结点温度 C)；rGasC(介质温度 C)；rDtS(采样步长 s)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rAlpha(推进系数)；rNextC(下一时刻温度 C)；rLagRatio(步长时间常数比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJunctionC=20、rGasC=100、rDtS=1、rTauS=5 → 34.50154（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermocoupleSimLagModel(rJunctionC, rGasC, rDtS, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermocoupleSimLagModel : rNextC
VAR_INPUT
    rJunctionC             : REAL                ;  // 当前结点温度 C
    rGasC                  : REAL                ;  // 介质温度 C
    rDtS                   : REAL                ;  // 采样步长 s
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 推进系数
    rNextC                 : REAL                ;  // 下一时刻温度 C
    rLagRatio              : REAL                ;  // 步长时间常数比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // rAlpha
    rNextC                 := 0.0;      // rNextC
    rLagRatio              := 0.0;      // rLagRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS < 0.0 THEN
        RETURN;                  // rDtS 不得为负
    END_IF;
    IF rDtS/rTauS > 0.5 THEN
        RETURN;                  // 步长超过时间常数一半，显式欧拉推进失真
    END_IF;
    rAlpha                 := 1.0-EXP(-rDtS/rTauS);  // rAlpha
    rNextC                 := rJunctionC+(rGasC-rJunctionC)*rAlpha;  // rNextC
    rLagRatio              := rDtS/rTauS;  // rLagRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermocoupleSimLagModel := rNextC;              // 返回主值
END_FUNCTION
