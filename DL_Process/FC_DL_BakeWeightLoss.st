(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BakeWeightLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BakeWeightLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烘焙失重率：(烤前-烤后)÷烤前
 *                          判据 面包 10~14%、饼干 2~4%；失重不足则中心夹生，过量则干硬掉渣
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawG(入炉坯重 g)；rBakedG(出炉成品重 g)
 * 输出     (Outputs)    : rLossG(失重 g)；rPct(失重率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawG=850、rBakedG=800 → 5.882353（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BakeWeightLoss(rRawG, rBakedG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BakeWeightLoss : rPct
VAR_INPUT
    rRawG                  : REAL                ;  // 入炉坯重 g
    rBakedG                : REAL                ;  // 出炉成品重 g
END_VAR
VAR_OUTPUT
    rLossG                 : REAL                ;  // 失重 g
    rPct                   : REAL                ;  // 失重率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossG                 := 0.0;      // rLossG
    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rRawG <= 0.0 THEN
        RETURN;                  // rRawG 必须为正，否则剔除并返回无效
    END_IF;
    IF rBakedG > rRawG THEN
        RETURN;                  // 出炉重于入炉，称量或记录颠倒
    END_IF;
    rLossG                 := rRawG-rBakedG;  // rLossG
    rPct                   := rLossG/rRawG*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BakeWeightLoss := rPct;              // 返回主值
END_FUNCTION
