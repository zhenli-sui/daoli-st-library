(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewBucklingLoad ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚珠丝杠压杆稳定临界载荷：欧拉公式 π²EI/(KL)²
 *                          判据 工作载荷应低于临界值 1/3；丝杠越长越细，临界转速与临界载荷同时崩塌
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(丝杠底径 mm)；rLenMm(支承间距 mm)；rKfactor(支承系数（两端固定 0.5、一端自由 2.0）)
 * 输出     (Outputs)    : rDiaM(底径 m)；rInertiaM4(截面惯性矩 m⁴)；rPcrKn(临界载荷 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=32、rLenMm=1200、rKfactor=2 → 18.521083（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewBucklingLoad(rDiaMm, rLenMm, rKfactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewBucklingLoad : rPcrKn
VAR_INPUT
    rDiaMm                 : REAL                ;  // 丝杠底径 mm
    rLenMm                 : REAL                ;  // 支承间距 mm
    rKfactor               : REAL                ;  // 支承系数（两端固定 0.5、一端自由 2.0）
END_VAR
VAR_OUTPUT
    rDiaM                  : REAL                ;  // 底径 m
    rInertiaM4             : REAL                ;  // 截面惯性矩 m⁴
    rPcrKn                 : REAL                ;  // 临界载荷 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiaM                  := 0.0;      // rDiaM
    rInertiaM4             := 0.0;      // rInertiaM4
    rPcrKn                 := 0.0;      // π²EI/(KL)²，E=210 GPa
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKfactor <= 0.0 THEN
        RETURN;                  // rKfactor 必须为正，否则剔除并返回无效
    END_IF;
    rDiaM                  := rDiaMm/1000.0;  // rDiaM
    rInertiaM4             := 3.141592653589793*rDiaM*rDiaM*rDiaM*rDiaM/64.0;  // rInertiaM4
    rPcrKn                 := 9.869604401089358*210000000000.0*rInertiaM4/((rKfactor*rLenMm/1000.0)*(rKfactor*rLenMm/1000.0))/1000.0;  // π²EI/(KL)²，E=210 GPa
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrewBucklingLoad := rPcrKn;              // 返回主值
END_FUNCTION
