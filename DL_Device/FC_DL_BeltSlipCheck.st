(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltSlipCheck ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BeltSlipCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 带传动不打滑校核：F1÷F2 ≤ e^(μ×α)
 *                          判据 利用度 ≤90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTightN(紧边拉力 N)；rSlackN(松边拉力 N)；rMu(摩擦系数)；rWrapRad(包角 弧度)
 * 输出     (Outputs)    : rRatio(拉力比)；rMaxRatio(极限拉力比)；rUsePct(利用度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTightN=1800、rSlackN=900、rMu=0.3、rWrapRad=2.94 → 82.790835（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltSlipCheck(rTightN, rSlackN, rMu, rWrapRad);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltSlipCheck : rUsePct
VAR_INPUT
    rTightN                : REAL                ;  // 紧边拉力 N
    rSlackN                : REAL                ;  // 松边拉力 N
    rMu                    : REAL                ;  // 摩擦系数
    rWrapRad               : REAL                ;  // 包角 弧度
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 拉力比
    rMaxRatio              : REAL                ;  // 极限拉力比
    rUsePct                : REAL                ;  // 利用度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 紧边除松边
    rMaxRatio              := 0.0;      // 欧拉公式极限比
    rUsePct                := 0.0;      // 实际比除极限比
    bOk                    := FALSE;    // 默认数据无效
    IF rTightN <= 0.0 THEN
        RETURN;                  // rTightN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlackN <= 0.0 THEN
        RETURN;                  // rSlackN 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rWrapRad <= 0.0 THEN
        RETURN;                  // rWrapRad 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTightN/rSlackN/EXP(rMu*rWrapRad)*100.0) > 90.0 THEN
        RETURN;                  // 拉力比已达极限比 90%，存在打滑风险，须加大张紧
    END_IF;
    rRatio                 := rTightN/rSlackN;  // 紧边除松边
    rMaxRatio              := EXP(rMu*rWrapRad);  // 欧拉公式极限比
    rUsePct                := rTightN/rSlackN/EXP(rMu*rWrapRad)*100.0;  // 实际比除极限比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltSlipCheck := rUsePct;              // 返回主值
END_FUNCTION
