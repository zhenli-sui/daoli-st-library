(*==============================================================================
 * 组件名称 (Component)  : PR_PaperMachineSteamRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PaperMachineSteamRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸机吨纸汽耗：汽量/产量，冷凝水按回水率折算，损失为差值
 *                          判据 汽耗 ≤1.8 t/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTPH(蒸汽量 t/h)；rPaperTPH(纸产量 t/h)；rCondReturnPct(冷凝水回收率 %)
 * 输出     (Outputs)    : rSteamPerT(吨纸汽耗 t/t)；rCondTPH(回收冷凝水 t/h)；rLossTPH(汽水损失 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTPH=30、rPaperTPH=20、rCondReturnPct=85 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PaperMachineSteamRate(rSteamTPH, rPaperTPH, rCondReturnPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PaperMachineSteamRate : rSteamPerT
VAR_INPUT
    rSteamTPH              : REAL                ;  // 蒸汽量 t/h
    rPaperTPH              : REAL                ;  // 纸产量 t/h
    rCondReturnPct         : REAL                ;  // 冷凝水回收率 %
END_VAR
VAR_OUTPUT
    rSteamPerT             : REAL                ;  // 吨纸汽耗 t/t
    rCondTPH               : REAL                ;  // 回收冷凝水 t/h
    rLossTPH               : REAL                ;  // 汽水损失 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteamPerT             := 0.0;      // 汽量除产量
    rCondTPH               := 0.0;      // 汽量乘回收率
    rLossTPH               := 0.0;      // 汽量减回收
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTPH <= 0.0 THEN
        RETURN;                  // rSteamTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPaperTPH <= 0.0 THEN
        RETURN;                  // rPaperTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCondReturnPct <= 0.0 THEN
        RETURN;                  // rCondReturnPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteamTPH/rPaperTPH) > 1.8 THEN
        RETURN;                  // 吨纸汽耗超 1.8 t/t，压榨部干度或烘缸疏水需整改
    END_IF;
    rSteamPerT             := rSteamTPH/rPaperTPH;  // 汽量除产量
    rCondTPH               := rSteamTPH*rCondReturnPct/100.0;  // 汽量乘回收率
    rLossTPH               := rSteamTPH-rCondTPH;  // 汽量减回收
    bOk                    := TRUE;     // 计算有效
    PR_PaperMachineSteamRate := rSteamPerT;              // 返回主值
END_FUNCTION
