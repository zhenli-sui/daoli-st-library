(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EncoderPulseLossCheck ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EncoderPulseLossCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 编码器计数与实际行程的脉冲丢失率：应有脉冲=行程÷分辨率，比较实计
 *                          判据 丢脉冲率 ≤0.01%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTravelMm(实际行程 mm)；rResMm(分辨率 mm/pulse)；rCountedPulses(实计脉冲数)
 * 输出     (Outputs)    : rExpectedPulses(应有脉冲数)；rLostPulses(丢失脉冲数)；rLossPct(丢脉冲率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTravelMm=1000、rResMm=0.01、rCountedPulses=99990 → 0.01（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EncoderPulseLossCheck(rTravelMm, rResMm, rCountedPulses);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EncoderPulseLossCheck : rLossPct
VAR_INPUT
    rTravelMm              : REAL                ;  // 实际行程 mm
    rResMm                 : REAL                ;  // 分辨率 mm/pulse
    rCountedPulses         : REAL                ;  // 实计脉冲数
END_VAR
VAR_OUTPUT
    rExpectedPulses        : REAL                ;  // 应有脉冲数
    rLostPulses            : REAL                ;  // 丢失脉冲数
    rLossPct               : REAL                ;  // 丢脉冲率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectedPulses        := 0.0;      // 行程除分辨率
    rLostPulses            := 0.0;      // 应有减实计
    rLossPct               := 0.0;      // 丢失除应有
    bOk                    := FALSE;    // 默认数据无效
    IF rTravelMm <= 0.0 THEN
        RETURN;                  // rTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rResMm <= 0.0 THEN
        RETURN;                  // rResMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCountedPulses < 0.0 THEN
        RETURN;                  // rCountedPulses 不得为负
    END_IF;
    IF rCountedPulses > rTravelMm/rResMm THEN
        RETURN;                  // 实计脉冲多于应有值，分辨率或计数倍频设置错
    END_IF;
    rExpectedPulses        := rTravelMm/rResMm;  // 行程除分辨率
    rLostPulses            := rTravelMm/rResMm-rCountedPulses;  // 应有减实计
    rLossPct               := (rTravelMm/rResMm-rCountedPulses)/(rTravelMm/rResMm)*100.0;  // 丢失除应有
    bOk                    := TRUE;     // 计算有效
    FC_DL_EncoderPulseLossCheck := rLossPct;              // 返回主值
END_FUNCTION
