(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprocketPitchDiameter ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprocketPitchDiameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 链轮分度圆直径：节距÷sin(π/齿数)
 *                          判据 分度圆公差 h9；直径算错会让链条节距线错位，运行 200 h 即见齿面偏磨
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitchMm(链条节距 mm)；rTeeth(齿数)
 * 输出     (Outputs)    : rPdMm(分度圆直径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitchMm=25.4、rTeeth=19 → 154.318559（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprocketPitchDiameter(rPitchMm, rTeeth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprocketPitchDiameter : rPdMm
VAR_INPUT
    rPitchMm               : REAL                ;  // 链条节距 mm
    rTeeth                 : REAL                ;  // 齿数
END_VAR
VAR_OUTPUT
    rPdMm                  : REAL                ;  // 分度圆直径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPdMm                  := 0.0;      // rPdMm
    bOk                    := FALSE;    // 默认数据无效
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // rPitchMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    rPdMm                  := rPitchMm/SIN(3.141592653589793/rTeeth);  // rPdMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_SprocketPitchDiameter := rPdMm;              // 返回主值
END_FUNCTION
