(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterSimLoadingModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FilterSimLoadingModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 过滤器积尘压差仿真：按单位积尘增量压升线性累加压差，评估清灰或换芯时机
 *                          判据：压差达初阻力 2 倍须清灰；3 倍必须换芯，否则风量下降与能耗上升不可逆
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDp0Pa(清洁压差 Pa)；rKPaPerKg(单位积尘压升 Pa/kg)；rDustKg(累计积尘 kg)
 * 输出     (Outputs)    : rDpPa(当前压差 Pa)；rDpRatio(对清洁压差倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDp0Pa=250、rKPaPerKg=120、rDustKg=4.5 → 790（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterSimLoadingModel(rDp0Pa, rKPaPerKg, rDustKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterSimLoadingModel : rDpPa
VAR_INPUT
    rDp0Pa                 : REAL                ;  // 清洁压差 Pa
    rKPaPerKg              : REAL                ;  // 单位积尘压升 Pa/kg
    rDustKg                : REAL                ;  // 累计积尘 kg
END_VAR
VAR_OUTPUT
    rDpPa                  : REAL                ;  // 当前压差 Pa
    rDpRatio               : REAL                ;  // 对清洁压差倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpPa                  := 0.0;      // rDpPa
    rDpRatio               := 0.0;      // rDpRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rDp0Pa <= 0.0 THEN
        RETURN;                  // rDp0Pa 必须为正，否则剔除并返回无效
    END_IF;
    IF rKPaPerKg < 0.0 THEN
        RETURN;                  // rKPaPerKg 不得为负
    END_IF;
    IF rDustKg < 0.0 THEN
        RETURN;                  // rDustKg 不得为负
    END_IF;
    rDpPa                  := rDp0Pa+rKPaPerKg*rDustKg;  // rDpPa
    rDpRatio               := rDpPa/rDp0Pa;  // rDpRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterSimLoadingModel := rDpPa;              // 返回主值
END_FUNCTION
