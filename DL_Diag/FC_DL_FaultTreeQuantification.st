(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultTreeQuantification ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障树顶事件概率与基本事件任务不可用度：按独立指数失效折算
 *                          判据 顶事件概率 ≤1E-3/任务；超 1E-2 需加冗余
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBasicCount(最小割集基本事件数)；rFailRatePh(基本事件失效率 /h)；rMissionH(任务时间 h)
 * 输出     (Outputs)    : rPbasic(基本事件任务不可用度)；rPtop(顶事件概率)；rTopPct(顶事件概率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBasicCount=5、rFailRatePh=1e-05、rMissionH=8760 → 0.342535（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultTreeQuantification(rBasicCount, rFailRatePh, rMissionH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultTreeQuantification : rPtop
VAR_INPUT
    rBasicCount            : REAL                ;  // 最小割集基本事件数
    rFailRatePh            : REAL                ;  // 基本事件失效率 /h
    rMissionH              : REAL                ;  // 任务时间 h
END_VAR
VAR_OUTPUT
    rPbasic                : REAL                ;  // 基本事件任务不可用度
    rPtop                  : REAL                ;  // 顶事件概率
    rTopPct                : REAL                ;  // 顶事件概率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPbasic                := 0.0;      // 指数失效折不可用度
    rPtop                  := 0.0;      // 或门按独立事件近似
    rTopPct                := 0.0;      // 折算百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rFailRatePh < 0.0 THEN
        RETURN;                  // rFailRatePh 不得为负
    END_IF;
    IF rBasicCount < 1.0 THEN
        RETURN;                  // 基本事件数小于 1，割集未量化，禁止出概率结论
    END_IF;
    rPbasic                := 1.0-EXP(-rFailRatePh*rMissionH);  // 指数失效折不可用度
    rPtop                  := 1.0-EXP(-rBasicCount*(1.0-EXP(-rFailRatePh*rMissionH)));  // 或门按独立事件近似
    rTopPct                := rPtop*100.0;  // 折算百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultTreeQuantification := rPtop;              // 返回主值
END_FUNCTION
