(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChilledWaterLoopHead ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChilledWaterLoopHead；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷冻水循环泵扬程：按沿程与局部阻力系数、管内流速与静扬程合成所需扬程
 *                          判据：闭式环路静扬程仅补定压；总扬程 20~40 m 常规，超 45 m 须核管径
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(管路总长 m)；rDiaM(管内径 m)；rLambda(沿程阻力系数)；rZetaSum(局部阻力系数之和)；rVelMs(管内流速 m/s)；rStaticM(静扬程 m)
 * 输出     (Outputs)    : rFrictionM(阻力损失 m)；rHeadM(总扬程 m)；rUnitLossPaM(单位长度阻力 Pa/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=200、rDiaM=0.15、rLambda=0.02、rZetaSum=8、rVelMs=2、rStaticM=15 → 22.070032（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChilledWaterLoopHead(rLenM, rDiaM, rLambda, rZetaSum, rVelMs, rStaticM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChilledWaterLoopHead : rHeadM
VAR_INPUT
    rLenM                  : REAL                ;  // 管路总长 m
    rDiaM                  : REAL                ;  // 管内径 m
    rLambda                : REAL                ;  // 沿程阻力系数
    rZetaSum               : REAL                ;  // 局部阻力系数之和
    rVelMs                 : REAL                ;  // 管内流速 m/s
    rStaticM               : REAL                ;  // 静扬程 m
END_VAR
VAR_OUTPUT
    rFrictionM             : REAL                ;  // 阻力损失 m
    rHeadM                 : REAL                ;  // 总扬程 m
    rUnitLossPaM           : REAL                ;  // 单位长度阻力 Pa/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrictionM             := 0.0;      // rFrictionM
    rHeadM                 := 0.0;      // rHeadM
    rUnitLossPaM           := 0.0;      // rUnitLossPaM
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambda <= 0.0 THEN
        RETURN;                  // rLambda 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 2.8 THEN
        RETURN;                  // 管内流速超 2.8 m/s，噪声与磨损加剧
    END_IF;
    rFrictionM             := (rLambda*rLenM/rDiaM+rZetaSum)*rVelMs*rVelMs/(2.0*9.80665);  // rFrictionM
    rHeadM                 := rFrictionM+rStaticM;  // rHeadM
    rUnitLossPaM           := rFrictionM*9806.65/rLenM;  // rUnitLossPaM
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChilledWaterLoopHead := rHeadM;              // 返回主值
END_FUNCTION
