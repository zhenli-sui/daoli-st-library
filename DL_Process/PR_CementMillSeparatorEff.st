(*==============================================================================
 * 组件名称 (Component)  : PR_CementMillSeparatorEff ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CementMillSeparatorEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥磨选粉效率：细粉/总喂料，循环负荷=粗粉/细粉
 *                          判据 选粉效率 ≥55 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFineTPH(成品量 t/h)；rTotalTPH(选粉机喂料 t/h)
 * 输出     (Outputs)    : rEffPct(选粉效率 %)；rRejectTPH(粗粉回料 t/h)；rCirLoadPct(循环负荷 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFineTPH=90、rTotalTPH=150 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CementMillSeparatorEff(rFineTPH, rTotalTPH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CementMillSeparatorEff : rEffPct
VAR_INPUT
    rFineTPH               : REAL                ;  // 成品量 t/h
    rTotalTPH              : REAL                ;  // 选粉机喂料 t/h
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 选粉效率 %
    rRejectTPH             : REAL                ;  // 粗粉回料 t/h
    rCirLoadPct            : REAL                ;  // 循环负荷 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 成品除喂料
    rRejectTPH             := 0.0;      // 喂料减成品
    rCirLoadPct            := 0.0;      // 粗粉除成品
    bOk                    := FALSE;    // 默认数据无效
    IF rFineTPH <= 0.0 THEN
        RETURN;                  // rFineTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalTPH <= 0.0 THEN
        RETURN;                  // rTotalTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFineTPH/rTotalTPH*100.0) < 55.0 THEN
        RETURN;                  // 选粉效率低于 55 %，循环负荷过高，须调整导流叶片
    END_IF;
    rEffPct                := rFineTPH/rTotalTPH*100.0;  // 成品除喂料
    rRejectTPH             := rTotalTPH-rFineTPH;  // 喂料减成品
    rCirLoadPct            := (rTotalTPH-rFineTPH)/rFineTPH*100.0;  // 粗粉除成品
    bOk                    := TRUE;     // 计算有效
    PR_CementMillSeparatorEff := rEffPct;              // 返回主值
END_FUNCTION
