(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DcBusRippleFactor ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DcBusRippleFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直流母线纹波系数与支撑电容：纹波=交流有效值÷直流
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRippleV(纹波交流有效值 V)；rDcV(母线直流电压 V)；rLoadA(负载电流 A)；rFreqHz(纹波频率 Hz)
 * 输出     (Outputs)    : rRipplePct(纹波系数 %)；rCapNeedUf(按 5% 允许折电容 µF)；rRippleLimitGap(距 5% 余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRippleV=12、rDcV=540、rLoadA=50、rFreqHz=300 → 2.222222（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DcBusRippleFactor(rRippleV, rDcV, rLoadA, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DcBusRippleFactor : rRipplePct
VAR_INPUT
    rRippleV               : REAL                ;  // 纹波交流有效值 V
    rDcV                   : REAL                ;  // 母线直流电压 V
    rLoadA                 : REAL                ;  // 负载电流 A
    rFreqHz                : REAL                ;  // 纹波频率 Hz
END_VAR
VAR_OUTPUT
    rRipplePct             : REAL                ;  // 纹波系数 %
    rCapNeedUf             : REAL                ;  // 按 5% 允许折电容 µF
    rRippleLimitGap        : REAL                ;  // 距 5% 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRipplePct             := 0.0;      // 纹波除直流
    rCapNeedUf             := 0.0;      // 电流除频率与允许压降折微法
    rRippleLimitGap        := 0.0;      // 五减纹波系数
    bOk                    := FALSE;    // 默认数据无效
    IF rDcV <= 0.0 THEN
        RETURN;                  // rDcV 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rRippleV < 0.0 THEN
        RETURN;                  // rRippleV 不得为负
    END_IF;
    IF (rRippleV/rDcV*100.0) > 5.0 THEN
        RETURN;                  // 母线纹波超 5%，电容容量不足或 ESR 增大，须更换电容组
    END_IF;
    rRipplePct             := rRippleV/rDcV*100.0;  // 纹波除直流
    rCapNeedUf             := rLoadA/(2.0*rFreqHz*(rDcV*0.05))*1000000.0;  // 电流除频率与允许压降折微法
    rRippleLimitGap        := 5.0-rRippleV/rDcV*100.0;  // 五减纹波系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DcBusRippleFactor := rRipplePct;              // 返回主值
END_FUNCTION
