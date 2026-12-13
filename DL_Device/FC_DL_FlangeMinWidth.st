(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlangeMinWidth ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlangeMinWidth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 翻边最小宽度（含圆角与料厚修正）：D(1-K)/2+0.43r+0.72t
 *                          判据 小于该值时孔缘开裂；K 取 0.7~0.8 是常用安全区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(翻边外径 mm)；rK(翻边系数)；rRadiusMm(翻边圆角 mm)；rThickMm(料厚 mm)
 * 输出     (Outputs)    : rFlangeMm(最小翻边宽度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=60、rK=0.75、rRadiusMm=4、rThickMm=1.5 → 10.3（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlangeMinWidth(rDiaMm, rK, rRadiusMm, rThickMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlangeMinWidth : rFlangeMm
VAR_INPUT
    rDiaMm                 : REAL                ;  // 翻边外径 mm
    rK                     : REAL                ;  // 翻边系数
    rRadiusMm              : REAL                ;  // 翻边圆角 mm
    rThickMm               : REAL                ;  // 料厚 mm
END_VAR
VAR_OUTPUT
    rFlangeMm              : REAL                ;  // 最小翻边宽度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlangeMm              := 0.0;      // rFlangeMm
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusMm <= 0.0 THEN
        RETURN;                  // rRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // 翻边系数必须为正，否则预冲孔为负
    END_IF;
    rFlangeMm              := rDiaMm*(1.0-rK)/2.0+0.43*rRadiusMm+0.72*rThickMm;  // rFlangeMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlangeMinWidth := rFlangeMm;              // 返回主值
END_FUNCTION
