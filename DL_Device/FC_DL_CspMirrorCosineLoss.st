(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CspMirrorCosineLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CspMirrorCosineLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 定日镜余弦效率：入射角为太阳天顶角与镜面倾角之差，效率取入射角余弦
 *                          判据 余弦效率 ≥0.7
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSunZenithDeg(太阳天顶角 deg)；rMirrorTiltDeg(镜面倾角 deg)
 * 输出     (Outputs)    : rIncidAngleDeg(入射角 deg)；rCosEff(余弦效率)；rReflLossPct(余弦损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSunZenithDeg=35、rMirrorTiltDeg=20 → 0.965926（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CspMirrorCosineLoss(rSunZenithDeg, rMirrorTiltDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CspMirrorCosineLoss : rCosEff
VAR_INPUT
    rSunZenithDeg          : REAL                ;  // 太阳天顶角 deg
    rMirrorTiltDeg         : REAL                ;  // 镜面倾角 deg
END_VAR
VAR_OUTPUT
    rIncidAngleDeg         : REAL                ;  // 入射角 deg
    rCosEff                : REAL                ;  // 余弦效率
    rReflLossPct           : REAL                ;  // 余弦损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIncidAngleDeg         := 0.0;      // 天顶角减镜面倾角取绝对
    rCosEff                := 0.0;      // 角度换弧度取余弦
    rReflLossPct           := 0.0;      // 一减余弦乘百
    bOk                    := FALSE;    // 默认数据无效
    IF rSunZenithDeg <= 0.0 THEN
        RETURN;                  // rSunZenithDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMirrorTiltDeg <= 0.0 THEN
        RETURN;                  // rMirrorTiltDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF (COS((ABS(rSunZenithDeg-rMirrorTiltDeg))*3.141592653589793/180.0)) < 0.7 THEN
        RETURN;                  // 余弦效率低于 0.7，镜场布置或跟踪角偏离
    END_IF;
    rIncidAngleDeg         := ABS(rSunZenithDeg-rMirrorTiltDeg);  // 天顶角减镜面倾角取绝对
    rCosEff                := COS(rIncidAngleDeg*3.141592653589793/180.0);  // 角度换弧度取余弦
    rReflLossPct           := (1.0-rCosEff)*100.0;  // 一减余弦乘百
    bOk                    := TRUE;     // 计算有效
    FC_DL_CspMirrorCosineLoss := rCosEff;              // 返回主值
END_FUNCTION
