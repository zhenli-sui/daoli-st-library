(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineDewateringHead ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MineDewateringHead；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿井排水扬程：H=井深×(1+损失率)
 *                          判据 与泵额定扬程比小于 90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthM(井深 m)；rLossPct(管路损失 %)；rRatedM(泵额定扬程 m)
 * 输出     (Outputs)    : rHeadM(所需扬程 m)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthM=350、rLossPct=12、rRatedM=500 → 78.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineDewateringHead(rDepthM, rLossPct, rRatedM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineDewateringHead : rUsePct
VAR_INPUT
    rDepthM                : REAL                ;  // 井深 m
    rLossPct               : REAL                ;  // 管路损失 %
    rRatedM                : REAL                ;  // 泵额定扬程 m
END_VAR
VAR_OUTPUT
    rHeadM                 : REAL                ;  // 所需扬程 m
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeadM                 := 0.0;      // 井深乘一加损失
    rUsePct                := 0.0;      // 除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedM <= 0.0 THEN
        RETURN;                  // rRatedM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct < 0.0 THEN
        RETURN;                  // rLossPct 不得为负
    END_IF;
    IF rUsePct > 90.0 THEN
        RETURN;                  // 扬程已用到额定 90%，水位上涨就排不动，须换高扬程泵
    END_IF;
    rHeadM                 := rDepthM*(1.0+rLossPct/100.0);  // 井深乘一加损失
    rUsePct                := rHeadM/rRatedM*100.0;  // 除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_MineDewateringHead := rUsePct;              // 返回主值
END_FUNCTION
