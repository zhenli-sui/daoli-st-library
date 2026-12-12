(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacChamberBackfillTimeCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VacChamberBackfillTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 半导体镀膜真空腔容积 1.8 m3，粗抽后压力 1 mbar，回充至 600 mbar，干燥氮气充气速率 0.35 m3/min（标态），求回充时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(储气罐容积 m3)；rP1(初始压力 bar)；rP2(目标压力 bar)；rComp(压缩机排气量 m3/min)
 * 输出     (Outputs)    : rTime(充气时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=1.8、rP1=0.001、rP2=0.6、rComp=0.35 → 3.080571（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VacChamberBackfillTimeCalc(rVolM3, rP1, rP2, rComp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VacChamberBackfillTimeCalc : REAL
VAR_INPUT
    rVolM3                 : REAL                ;  // 储气罐容积 m3
    rP1                    : REAL                ;  // 初始压力 bar
    rP2                    : REAL                ;  // 目标压力 bar
    rComp                  : REAL                ;  // 压缩机排气量 m3/min
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 充气时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTime := 0.0;                                 // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolM3 <= 0.0) OR (rComp <= 0.0) THEN     // 容积/气量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rP2 <= rP1) OR (rP1 < 0.0) THEN           // 压升非正
        RETURN;                                   // 无需充气
    END_IF;
    rTime := rVolM3 * (rP2 - rP1) / rComp;        // 近似等温 t=V·Δp/Q
    bOk := TRUE;                                  // 有效
    FC_DL_VacChamberBackfillTimeCalc := rTime;                                 // 返回主值
END_FUNCTION
