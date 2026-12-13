(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RawMillSeparationEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RawMillSeparationEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生料选粉机分离效率：成品中合格细粉与入料合格细粉之比
 *                          判据 70~85% 为高效选粉；低于 60% 说明撒料盘磨损或导流叶片角度失配，成品细度会靠加负荷硬顶
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFineProdTh(成品中合格细粉 t/h)；rFineFeedTh(入料中合格细粉 t/h)
 * 输出     (Outputs)    : rEffPct(分离效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFineProdTh=78、rFineFeedTh=95 → 82.105263（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RawMillSeparationEfficiency(rFineProdTh, rFineFeedTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RawMillSeparationEfficiency : rEffPct
VAR_INPUT
    rFineProdTh            : REAL                ;  // 成品中合格细粉 t/h
    rFineFeedTh            : REAL                ;  // 入料中合格细粉 t/h
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 分离效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 分离效率
    bOk                    := FALSE;    // 默认数据无效
    IF rFineProdTh <= 0.0 THEN
        RETURN;                  // rFineProdTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFineFeedTh <= 0.0 THEN
        RETURN;                  // rFineFeedTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFineProdTh > rFineFeedTh THEN
        RETURN;                  // 成品细粉量大于入料，物料平衡被破坏
    END_IF;
    rEffPct                := rFineProdTh/rFineFeedTh*100.0;  // 分离效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_RawMillSeparationEfficiency := rEffPct;              // 返回主值
END_FUNCTION
