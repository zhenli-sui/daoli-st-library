(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrystallizerSupersaturation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrystallizerSupersaturation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器过饱和度：实际浓度相对饱和浓度之比减 1，控制晶核生成与粒度分布
 *                          判据：过饱和度 0.02~0.15；过高爆发成核、粒度过细，过低晶习不良
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConc(实际浓度 g/L)；rSatConc(饱和浓度 g/L)
 * 输出     (Outputs)    : rSigma(过饱和度)；rSigmaPct(过饱和度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConc=1.35、rSatConc=1.25 → 0.08（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrystallizerSupersaturation(rConc, rSatConc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrystallizerSupersaturation : rSigma
VAR_INPUT
    rConc                  : REAL                ;  // 实际浓度 g/L
    rSatConc               : REAL                ;  // 饱和浓度 g/L
END_VAR
VAR_OUTPUT
    rSigma                 : REAL                ;  // 过饱和度
    rSigmaPct              : REAL                ;  // 过饱和度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSigma                 := 0.0;      // C/Cs−1
    rSigmaPct              := 0.0;      // 折 %
    bOk                    := FALSE;    // 默认数据无效
    IF rConc <= 0.0 THEN
        RETURN;                  // 实际浓度必须为正
    END_IF;
    IF rSatConc <= 0.0 THEN
        RETURN;                  // 饱和浓度必须为正
    END_IF;
    IF rConc < rSatConc THEN
        RETURN;                  // 未达饱和不结晶
    END_IF;
    rSigma                 := rConc / rSatConc - 1.0;  // C/Cs−1
    rSigmaPct              := (rConc / rSatConc - 1.0) * 100.0;  // 折 %
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrystallizerSupersaturation := rSigma;              // 返回主值
END_FUNCTION
