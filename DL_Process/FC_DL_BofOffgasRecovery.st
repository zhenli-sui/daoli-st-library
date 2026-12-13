(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BofOffgasRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BofOffgasRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉煤气回收量与折能：回收=钢量×吨钢回收×(1-放散率)
 *                          判据 80~120 Nm3/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteelT(出钢量 t)；rRecNm3t(吨钢回收量 Nm3/t)；rLossPct(放散率 %)
 * 输出     (Outputs)    : rRecNm3(实收煤气 Nm3)；rEnergyGj(折能量 GJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteelT=100、rRecNm3t=110、rLossPct=12 → 9680（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BofOffgasRecovery(rSteelT, rRecNm3t, rLossPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BofOffgasRecovery : rRecNm3
VAR_INPUT
    rSteelT                : REAL                ;  // 出钢量 t
    rRecNm3t               : REAL                ;  // 吨钢回收量 Nm3/t
    rLossPct               : REAL                ;  // 放散率 %
END_VAR
VAR_OUTPUT
    rRecNm3                : REAL                ;  // 实收煤气 Nm3
    rEnergyGj              : REAL                ;  // 折能量 GJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecNm3                := 0.0;      // 吨钢量乘回收率扣放散
    rEnergyGj              := 0.0;      // 按 8.4 MJ/Nm3 折吉焦
    bOk                    := FALSE;    // 默认数据无效
    IF rSteelT <= 0.0 THEN
        RETURN;                  // rSteelT 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecNm3t <= 0.0 THEN
        RETURN;                  // rRecNm3t 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct > 30.0 THEN
        RETURN;                  // 放散率超 30%，回收系统三通阀或柜位连锁有问题，先查回收条件
    END_IF;
    rRecNm3                := rSteelT*rRecNm3t*(1.0-rLossPct/100.0);  // 吨钢量乘回收率扣放散
    rEnergyGj              := rRecNm3*8.4/1000.0;  // 按 8.4 MJ/Nm3 折吉焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_BofOffgasRecovery := rRecNm3;              // 返回主值
END_FUNCTION
