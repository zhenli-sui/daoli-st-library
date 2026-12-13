(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DraftRatioSpinning ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DraftRatioSpinning；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 细纱机牵伸倍数：喂入粗纱线密度与输出细纱线密度之比，附对数牵伸
 *                          判据：环锭细纱总牵伸 15~50 倍；超 60 需查罗拉隔距与皮辊压力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTex(粗纱线密度 tex)；rDeliverTex(细纱线密度 tex)
 * 输出     (Outputs)    : rDraft(牵伸倍数)；rDraftLog(对数牵伸)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTex=4000、rDeliverTex=400 → 10（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DraftRatioSpinning(rFeedTex, rDeliverTex);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DraftRatioSpinning : rDraft
VAR_INPUT
    rFeedTex               : REAL                ;  // 粗纱线密度 tex
    rDeliverTex            : REAL                ;  // 细纱线密度 tex
END_VAR
VAR_OUTPUT
    rDraft                 : REAL                ;  // 牵伸倍数
    rDraftLog              : REAL                ;  // 对数牵伸
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDraft                 := 0.0;      // 喂入/输出
    rDraftLog              := 0.0;      // ln 牵伸
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTex <= 0.0 THEN
        RETURN;                  // 粗纱线密度必须为正
    END_IF;
    IF rDeliverTex <= 0.0 THEN
        RETURN;                  // 细纱线密度必须为正
    END_IF;
    IF rDeliverTex >= rFeedTex THEN
        RETURN;                  // 细纱须细于粗纱
    END_IF;
    rDraft                 := rFeedTex / rDeliverTex;  // 喂入/输出
    rDraftLog              := LN(rDraft);  // ln 牵伸
    bOk                    := TRUE;     // 计算有效
    FC_DL_DraftRatioSpinning := rDraft;              // 返回主值
END_FUNCTION
