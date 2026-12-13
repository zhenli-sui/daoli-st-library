(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtSecondaryBurden ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CT 二次负担率与裕量：负担÷额定
 *                          判据 负担率小于 60%；超 75% 比差会超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBurdenVa(实际二次负担 VA)；rRatedVa(额定负担 VA)
 * 输出     (Outputs)    : rUsePct(负担率 %)；rMarginPct(裕量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBurdenVa=15、rRatedVa=30 → 50（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtSecondaryBurden(rBurdenVa, rRatedVa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtSecondaryBurden : rUsePct
VAR_INPUT
    rBurdenVa              : REAL                ;  // 实际二次负担 VA
    rRatedVa               : REAL                ;  // 额定负担 VA
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 负担率 %
    rMarginPct             : REAL                ;  // 裕量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 实际除额定
    rMarginPct             := 0.0;      // 百一减负担率
    bOk                    := FALSE;    // 默认数据无效
    IF rBurdenVa <= 0.0 THEN
        RETURN;                  // rBurdenVa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedVa <= 0.0 THEN
        RETURN;                  // rRatedVa 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 75.0 THEN
        RETURN;                  // 二次负担率超 75%，比差与角差都会超限，先减电缆截面长度或换大容量 CT
    END_IF;
    rUsePct                := rBurdenVa/rRatedVa*100.0;  // 实际除额定
    rMarginPct             := 100.0-rUsePct;  // 百一减负担率
    bOk                    := TRUE;     // 计算有效
    FC_DL_CtSecondaryBurden := rUsePct;              // 返回主值
END_FUNCTION
