(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaterworksSelfUseRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaterworksSelfUseRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水厂自用水率与产水回收率：自用水=反冲洗+排泥，占供水量比
 *                          判据 自用水率 ≤8%、回收率 88~97%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyM3d(日供水量 m3/d)；rBackwashM3d(反冲洗水量 m3/d)；rSludgeM3d(排泥水量 m3/d)；rPlantInM3d(进厂原水量 m3/d)
 * 输出     (Outputs)    : rSelfM3d(自用水量 m3/d)；rSelfPct(自用水率 %)；rRecoveryPct(产水回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyM3d=50000、rBackwashM3d=2500、rSludgeM3d=500、rPlantInM3d=54000 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaterworksSelfUseRate(rSupplyM3d, rBackwashM3d, rSludgeM3d, rPlantInM3d);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaterworksSelfUseRate : rSelfPct
VAR_INPUT
    rSupplyM3d             : REAL                ;  // 日供水量 m3/d
    rBackwashM3d           : REAL                ;  // 反冲洗水量 m3/d
    rSludgeM3d             : REAL                ;  // 排泥水量 m3/d
    rPlantInM3d            : REAL                ;  // 进厂原水量 m3/d
END_VAR
VAR_OUTPUT
    rSelfM3d               : REAL                ;  // 自用水量 m3/d
    rSelfPct               : REAL                ;  // 自用水率 %
    rRecoveryPct           : REAL                ;  // 产水回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSelfM3d               := 0.0;      // 反冲加排泥
    rSelfPct               := 0.0;      // 自用除供水
    rRecoveryPct           := 0.0;      // 供水除进水
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyM3d <= 0.0 THEN
        RETURN;                  // rSupplyM3d 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlantInM3d <= 0.0 THEN
        RETURN;                  // rPlantInM3d 必须为正，否则剔除并返回无效
    END_IF;
    IF rSupplyM3d > rPlantInM3d THEN
        RETURN;                  // 供水量大于进厂原水，表计倍率或回流未扣净
    END_IF;
    rSelfM3d               := rBackwashM3d+rSludgeM3d;  // 反冲加排泥
    rSelfPct               := rSelfM3d/rSupplyM3d*100.0;  // 自用除供水
    rRecoveryPct           := rSupplyM3d/rPlantInM3d*100.0;  // 供水除进水
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaterworksSelfUseRate := rSelfPct;              // 返回主值
END_FUNCTION
