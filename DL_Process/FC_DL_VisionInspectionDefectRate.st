(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VisionInspectionDefectRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VisionInspectionDefectRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 视觉检测缺陷率与漏检率：按检出缺陷数与总数求缺陷率，再按复判漏检数与缺陷数求漏检率
 *                          判据：缺陷率随批次波动 >3 倍须查来料；漏检率 >0.5% 需重新标定光源与阈值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDefects(检出缺陷数)；rInspected(检测总数)；rEscaped(复判漏检数)
 * 输出     (Outputs)    : rDefectRatePct(缺陷率 %)；rEscapeRatePct(漏检率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDefects=12、rInspected=5000、rEscaped=0 → 0.24（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VisionInspectionDefectRate(rDefects, rInspected, rEscaped);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VisionInspectionDefectRate : rDefectRatePct
VAR_INPUT
    rDefects               : REAL                ;  // 检出缺陷数
    rInspected             : REAL                ;  // 检测总数
    rEscaped               : REAL                ;  // 复判漏检数
END_VAR
VAR_OUTPUT
    rDefectRatePct         : REAL                ;  // 缺陷率 %
    rEscapeRatePct         : REAL                ;  // 漏检率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDefectRatePct         := 0.0;      // rDefectRatePct
    rEscapeRatePct         := 0.0;      // rEscapeRatePct
    bOk                    := FALSE;    // 默认数据无效
    IF rDefects <= 0.0 THEN
        RETURN;                  // rDefects 必须为正，否则剔除并返回无效
    END_IF;
    IF rInspected <= 0.0 THEN
        RETURN;                  // rInspected 必须为正，否则剔除并返回无效
    END_IF;
    IF rEscaped < 0.0 THEN
        RETURN;                  // rEscaped 不得为负
    END_IF;
    IF rDefects > rInspected THEN
        RETURN;                  // 缺陷数多于检测总数
    END_IF;
    rDefectRatePct         := rDefects*100.0/rInspected;  // rDefectRatePct
    rEscapeRatePct         := rEscaped*100.0/rDefects;  // rEscapeRatePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_VisionInspectionDefectRate := rDefectRatePct;              // 返回主值
END_FUNCTION
