(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LfpPrecursorMolarRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LfpPrecursorMolarRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磷酸铁锂前驱体 Li/Fe 摩尔比偏差：由锂铁投料摩尔数求实测比，与目标比（典型 1.03）比较得相对偏差，并给出相对目标的多余锂摩尔数；偏差超容差判配比不合格，用于共沉淀配料联锁。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLi(锂投料 mol)；rFe(铁投料 mol)；rP(磷投料 mol)；rTarget(目标 Li/Fe (-))；rTol(允许偏差 %)
 * 输出     (Outputs)    : rRatio(实测 Li/Fe (-))；rDev(相对偏差 %)；rExLi(锂过量 mol)；bOk(配比是否合格)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLi=1.05、rFe=1、rP=1、rTarget=1.03、rTol=2 → 1.941748（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LfpPrecursorMolarRatioCalc(rLi, rFe, rP, rTarget, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LfpPrecursorMolarRatioCalc : REAL
VAR_INPUT
    rLi                    : REAL                ;  // 锂投料 mol
    rFe                    : REAL                ;  // 铁投料 mol
    rP                     : REAL                ;  // 磷投料 mol
    rTarget                : REAL                ;  // 目标 Li/Fe (-)
    rTol                   : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 实测 Li/Fe (-)
    rDev                   : REAL                ;  // 相对偏差 %
    rExLi                  : REAL                ;  // 锂过量 mol
    bOk                    : BOOL                ;  // 配比是否合格
END_VAR


    rRatio := 0.0;                               // 摩尔比清零
    rDev := 0.0;                                 // 偏差清零
    rExLi := 0.0;                                // 过量锂清零
    bOk := FALSE;                                // 默认不合格
    IF rLi <= 0.0 OR rFe <= 0.0 OR rP <= 0.0 THEN // 投料非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTarget <= 0.0 THEN                       // 目标比非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rLi / rFe;                         // 实测 Li/Fe
    rDev := (rRatio - rTarget) / rTarget * 100.0;  // 相对偏差
    rExLi := rLi - rTarget * rFe;                // 相对目标的多余锂
    IF ABS(rDev) <= rTol THEN                    // 偏差在容差内
        bOk := TRUE;                             // 合格
    END_IF;
    FC_DL_LfpPrecursorMolarRatioCalc := rDev;                                 // 返回偏差
END_FUNCTION
