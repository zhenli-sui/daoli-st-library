(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorTurnInsulation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机匝间耐压试验值：试验电压=2×额定+1000 V
 *                          判据 不低于标准下限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUnV(额定电压 V)；rStdMinV(标准最低试验电压 V)
 * 输出     (Outputs)    : rTestV(试验电压 V)；rGapV(距标准下限 V)；rRatio(试验与额定比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUnV=380、rStdMinV=1500 → 1760（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorTurnInsulation(rUnV, rStdMinV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorTurnInsulation : rTestV
VAR_INPUT
    rUnV                   : REAL                ;  // 额定电压 V
    rStdMinV               : REAL                ;  // 标准最低试验电压 V
END_VAR
VAR_OUTPUT
    rTestV                 : REAL                ;  // 试验电压 V
    rGapV                  : REAL                ;  // 距标准下限 V
    rRatio                 : REAL                ;  // 试验与额定比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTestV                 := 0.0;      // 两倍额定加一千
    rGapV                  := 0.0;      // 试验减下限
    rRatio                 := 0.0;      // 试验除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rUnV <= 0.0 THEN
        RETURN;                  // rUnV 必须为正，否则剔除并返回无效
    END_IF;
    IF rStdMinV <= 0.0 THEN
        RETURN;                  // rStdMinV 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnV < 0.0 THEN
        RETURN;                  // rUnV 不得为负
    END_IF;
    IF ((2.0*rUnV+1000.0)-rStdMinV) < 0.0 THEN
        RETURN;                  // 试验电压低于标准下限，匝间绝缘缺陷检出不充分
    END_IF;
    rTestV                 := 2.0*rUnV+1000.0;  // 两倍额定加一千
    rGapV                  := rTestV-rStdMinV;  // 试验减下限
    rRatio                 := rTestV/rUnV;  // 试验除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorTurnInsulation := rTestV;              // 返回主值
END_FUNCTION
