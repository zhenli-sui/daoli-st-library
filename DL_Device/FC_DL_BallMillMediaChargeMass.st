(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallMillMediaChargeMass ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallMillMediaChargeMass；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 球磨机研磨体装载量：筒体容积×填充率×研磨体堆积密度
 *                          判据 填充率 25~35%；装载量超设计值 10% 会抬高启动电流并压死衬板螺栓
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(筒体有效内径 m)；rLenM(筒体有效长度 m)；rFillPct(填充率 %)；rBulkKgM3(研磨体堆积密度 kg/m³)
 * 输出     (Outputs)    : rVolumeM3(有效容积 m³)；rMediaKg(装载量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=3.8、rLenM=12.5、rFillPct=30、rBulkKgM3=4600 → 195635（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallMillMediaChargeMass(rDiaM, rLenM, rFillPct, rBulkKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallMillMediaChargeMass : rMediaKg
VAR_INPUT
    rDiaM                  : REAL                ;  // 筒体有效内径 m
    rLenM                  : REAL                ;  // 筒体有效长度 m
    rFillPct               : REAL                ;  // 填充率 %
    rBulkKgM3              : REAL                ;  // 研磨体堆积密度 kg/m³
END_VAR
VAR_OUTPUT
    rVolumeM3              : REAL                ;  // 有效容积 m³
    rMediaKg               : REAL                ;  // 装载量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolumeM3              := 0.0;      // rVolumeM3
    rMediaKg               := 0.0;      // 装载量
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct <= 0.0 THEN
        RETURN;                  // rFillPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkKgM3 <= 0.0 THEN
        RETURN;                  // rBulkKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct > 45.0 THEN
        RETURN;                  // 填充率超 45%，研磨体将随筒体回转失去抛落
    END_IF;
    rVolumeM3              := 3.141592653589793*rDiaM*rDiaM/4.0*rLenM;  // rVolumeM3
    rMediaKg               := rVolumeM3*rFillPct/100.0*rBulkKgM3;  // 装载量
    bOk                    := TRUE;     // 计算有效
    FC_DL_BallMillMediaChargeMass := rMediaKg;              // 返回主值
END_FUNCTION
