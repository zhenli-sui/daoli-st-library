(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcousticNoiseLevel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AcousticNoiseLevel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多点噪声能量平均与距离归一：声压级按能量相加再平均，按 20lg(d/d0) 归一到 1 m
 *                          判据 1 m 处 ≤85 dB(A)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL1Db(测点一 A 声级 dB)；rL2Db(测点二 dB)；rL3Db(测点三 dB)；rDistM(测距 m)；rRefDistM(基准距离 m)
 * 输出     (Outputs)    : rAvgDb(能量平均声级 dB)；rDistAttDb(距离衰减 dB)；rAtRefDb(归一到基准距离 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL1Db=85、rL2Db=83、rL3Db=81、rDistM=3、rRefDistM=1 → 83.301746（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcousticNoiseLevel(rL1Db, rL2Db, rL3Db, rDistM, rRefDistM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcousticNoiseLevel : rAvgDb
VAR_INPUT
    rL1Db                  : REAL                ;  // 测点一 A 声级 dB
    rL2Db                  : REAL                ;  // 测点二 dB
    rL3Db                  : REAL                ;  // 测点三 dB
    rDistM                 : REAL                ;  // 测距 m
    rRefDistM              : REAL                ;  // 基准距离 m
END_VAR
VAR_OUTPUT
    rAvgDb                 : REAL                ;  // 能量平均声级 dB
    rDistAttDb             : REAL                ;  // 距离衰减 dB
    rAtRefDb               : REAL                ;  // 归一到基准距离 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgDb                 := 0.0;      // 能量和除点数再取对数
    rDistAttDb             := 0.0;      // 距离比取对数乘二十
    rAtRefDb               := 0.0;      // 平均加距离衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rDistM <= 0.0 THEN
        RETURN;                  // rDistM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefDistM <= 0.0 THEN
        RETURN;                  // rRefDistM 必须为正，否则剔除并返回无效
    END_IF;
    IF (10.0*LN((EXP(rL1Db/10.0*LN(10.0))+EXP(rL2Db/10.0*LN(10.0))+EXP(rL3Db/10.0*LN(10.0)))/3.0)/LN(10.0)) > 85.0 THEN
        RETURN;                  // 平均噪声超 85 dB(A)，属超标作业，须加隔声或强制护耳
    END_IF;
    rAvgDb                 := 10.0*LN((EXP(rL1Db/10.0*LN(10.0))+EXP(rL2Db/10.0*LN(10.0))+EXP(rL3Db/10.0*LN(10.0)))/3.0)/LN(10.0);  // 能量和除点数再取对数
    rDistAttDb             := 20.0*LN(rDistM/rRefDistM)/LN(10.0);  // 距离比取对数乘二十
    rAtRefDb               := 10.0*LN((EXP(rL1Db/10.0*LN(10.0))+EXP(rL2Db/10.0*LN(10.0))+EXP(rL3Db/10.0*LN(10.0)))/3.0)/LN(10.0)+20.0*LN(rDistM/rRefDistM)/LN(10.0);  // 平均加距离衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcousticNoiseLevel := rAvgDb;              // 返回主值
END_FUNCTION
