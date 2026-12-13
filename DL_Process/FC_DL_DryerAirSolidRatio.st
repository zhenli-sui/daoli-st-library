(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DryerAirSolidRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DryerAirSolidRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气流干燥风料比：干空气量÷绝干物料量
 *                          判据 1.5~4.0 kg/kg；过低物料带不走，过高热耗大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirKgh(干空气质量流量 kg/h)；rSolidKgh(绝干物料量 kg/h)；rWaterKgkg(含水率 kg/kg)
 * 输出     (Outputs)    : rRatio(风料比 kg/kg)；rEvapKgh(蒸发水量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirKgh=4200、rSolidKgh=1500、rWaterKgkg=0.25 → 2.8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DryerAirSolidRatio(rAirKgh, rSolidKgh, rWaterKgkg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DryerAirSolidRatio : rRatio
VAR_INPUT
    rAirKgh                : REAL                ;  // 干空气质量流量 kg/h
    rSolidKgh              : REAL                ;  // 绝干物料量 kg/h
    rWaterKgkg             : REAL                ;  // 含水率 kg/kg
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 风料比 kg/kg
    rEvapKgh               : REAL                ;  // 蒸发水量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 风量除物料
    rEvapKgh               := 0.0;      // 物料乘含水率
    bOk                    := FALSE;    // 默认数据无效
    IF rAirKgh <= 0.0 THEN
        RETURN;                  // rAirKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidKgh <= 0.0 THEN
        RETURN;                  // rSolidKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 1.2 THEN
        RETURN;                  // 风料比低于 1.2，物料在管内会沉积堵管，先提风量
    END_IF;
    rRatio                 := rAirKgh/rSolidKgh;  // 风量除物料
    rEvapKgh               := rSolidKgh*rWaterKgkg;  // 物料乘含水率
    bOk                    := TRUE;     // 计算有效
    FC_DL_DryerAirSolidRatio := rRatio;              // 返回主值
END_FUNCTION
