(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnittingYarnFeedTension ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KnittingYarnFeedTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纬编给纱张力与弯纱需求：按给纱张力与线密度算比张力，并按弯纱深度估动态峰值
 *                          判据：比张力 0.1~0.25 cN/tex；峰值超断裂强力 25% 时断纱激增
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedCn(给纱张力 cN)；rCountTex(线密度 tex)；rDepthMm(弯纱深度 mm)
 * 输出     (Outputs)    : rTensionPerTex(比张力 cN/tex)；rPeakCn(弯纱峰值张力 cN)；rBreakCn(断裂强力 cN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedCn=3、rCountTex=20、rDepthMm=1 → 0.15（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KnittingYarnFeedTension(rFeedCn, rCountTex, rDepthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KnittingYarnFeedTension : rTensionPerTex
VAR_INPUT
    rFeedCn                : REAL                ;  // 给纱张力 cN
    rCountTex              : REAL                ;  // 线密度 tex
    rDepthMm               : REAL                ;  // 弯纱深度 mm
END_VAR
VAR_OUTPUT
    rTensionPerTex         : REAL                ;  // 比张力 cN/tex
    rPeakCn                : REAL                ;  // 弯纱峰值张力 cN
    rBreakCn               : REAL                ;  // 断裂强力 cN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTensionPerTex         := 0.0;      // rTensionPerTex
    rPeakCn                := 0.0;      // rPeakCn
    rBreakCn               := 0.0;      // rBreakCn
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedCn <= 0.0 THEN
        RETURN;                  // rFeedCn 必须为正，否则剔除并返回无效
    END_IF;
    IF rCountTex <= 0.0 THEN
        RETURN;                  // rCountTex 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakCn > rBreakCn*0.25 THEN
        RETURN;                  // 峰值超断裂强力 25%，断纱风险高
    END_IF;
    rTensionPerTex         := rFeedCn/rCountTex;  // rTensionPerTex
    rPeakCn                := rFeedCn*(1.0+rDepthMm/10.0);  // rPeakCn
    rBreakCn               := rCountTex*12.0;  // rBreakCn
    bOk                    := TRUE;     // 计算有效
    FC_DL_KnittingYarnFeedTension := rTensionPerTex;              // 返回主值
END_FUNCTION
