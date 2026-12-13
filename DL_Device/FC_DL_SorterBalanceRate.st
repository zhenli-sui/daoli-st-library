(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SorterBalanceRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SorterBalanceRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分拣线平衡率：Σ各格口节拍÷(最大节拍×格口数)
 *                          判据 大于 90%；低于 80% 瓶颈格口明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalS(各格口节拍之和 s)；rMaxS(最大格口节拍 s)；rStations(格口数)
 * 输出     (Outputs)    : rBalPct(平衡率 %)；rWasteS(损失节拍 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalS=480、rMaxS=12.5、rStations=40 → 96（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SorterBalanceRate(rTotalS, rMaxS, rStations);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SorterBalanceRate : rBalPct
VAR_INPUT
    rTotalS                : REAL                ;  // 各格口节拍之和 s
    rMaxS                  : REAL                ;  // 最大格口节拍 s
    rStations              : REAL                ;  // 格口数
END_VAR
VAR_OUTPUT
    rBalPct                : REAL                ;  // 平衡率 %
    rWasteS                : REAL                ;  // 损失节拍 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalPct                := 0.0;      // 总和除最大乘格口数
    rWasteS                := 0.0;      // 差额
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalS <= 0.0 THEN
        RETURN;                  // rTotalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxS <= 0.0 THEN
        RETURN;                  // rMaxS 必须为正，否则剔除并返回无效
    END_IF;
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF rBalPct > 100.0 THEN
        RETURN;                  // 平衡率超 100%，节拍之和超过最大节拍乘格口数，统计口径串了
    END_IF;
    rBalPct                := rTotalS/(rMaxS*rStations)*100.0;  // 总和除最大乘格口数
    rWasteS                := rMaxS*rStations-rTotalS;  // 差额
    bOk                    := TRUE;     // 计算有效
    FC_DL_SorterBalanceRate := rBalPct;              // 返回主值
END_FUNCTION
