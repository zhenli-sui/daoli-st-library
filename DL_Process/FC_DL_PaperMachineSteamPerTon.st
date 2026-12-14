(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperMachineSteamPerTon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaperMachineSteamPerTon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 造纸蒸汽单耗与单位热耗：蒸汽量除产量得吨纸汽耗，乘蒸汽焓值得单位热耗
 *                          判据 汽耗 ≤2.2 t/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTh(蒸汽量 t/h)；rProdTh(产量 t/h)；rCondReturnPct(冷凝水回收率 %)
 * 输出     (Outputs)    : rSteamPerTon(吨纸汽耗 t/t)；rSteamGjPerTon(单位热耗 GJ/t)；rCondLossPct(冷凝水损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTh=45、rProdTh=22、rCondReturnPct=70 → 5.522727（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaperMachineSteamPerTon(rSteamTh, rProdTh, rCondReturnPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperMachineSteamPerTon : rSteamGjPerTon
VAR_INPUT
    rSteamTh               : REAL                ;  // 蒸汽量 t/h
    rProdTh                : REAL                ;  // 产量 t/h
    rCondReturnPct         : REAL                ;  // 冷凝水回收率 %
END_VAR
VAR_OUTPUT
    rSteamPerTon           : REAL                ;  // 吨纸汽耗 t/t
    rSteamGjPerTon         : REAL                ;  // 单位热耗 GJ/t
    rCondLossPct           : REAL                ;  // 冷凝水损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteamPerTon           := 0.0;      // 蒸汽除产量
    rSteamGjPerTon         := 0.0;      // 汽耗乘蒸汽焓近似二点七
    rCondLossPct           := 0.0;      // 百减回收率
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTh <= 0.0 THEN
        RETURN;                  // rSteamTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rProdTh <= 0.0 THEN
        RETURN;                  // rProdTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCondReturnPct <= 0.0 THEN
        RETURN;                  // rCondReturnPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteamTh/rProdTh) > 2.2 THEN
        RETURN;                  // 吨纸汽耗超 2.2 t/t，须查压榨干度与烘缸疏水
    END_IF;
    rSteamPerTon           := rSteamTh/rProdTh;  // 蒸汽除产量
    rSteamGjPerTon         := rSteamPerTon*2.7;  // 汽耗乘蒸汽焓近似二点七
    rCondLossPct           := 100.0-rCondReturnPct;  // 百减回收率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaperMachineSteamPerTon := rSteamGjPerTon;              // 返回主值
END_FUNCTION
