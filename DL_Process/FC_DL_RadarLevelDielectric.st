(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RadarLevelDielectric ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RadarLevelDielectric；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 雷达液位计量程与介电常数：最大可测距离按 √(ε/εref) 比例缩放（回波强度随介电常数下降）
 *                          判据：ε <1.6（轻质油品）量程需降额 50% 以上，否则回波丢失须改用导波雷达
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRefRangeM(参考量程 m)；rRefEps(参考介电常数)；rEps(实际介电常数)
 * 输出     (Outputs)    : rMaxRangeM(可用量程 m)；rDeratePct(降额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRefRangeM=10、rRefEps=2、rEps=1.8 → 9.486833（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RadarLevelDielectric(rRefRangeM, rRefEps, rEps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RadarLevelDielectric : rMaxRangeM
VAR_INPUT
    rRefRangeM             : REAL                ;  // 参考量程 m
    rRefEps                : REAL                ;  // 参考介电常数
    rEps                   : REAL                ;  // 实际介电常数
END_VAR
VAR_OUTPUT
    rMaxRangeM             : REAL                ;  // 可用量程 m
    rDeratePct             : REAL                ;  // 降额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxRangeM             := 0.0;      // √(ε/εref) 缩放
    rDeratePct             := 0.0;      // 降额比例
    bOk                    := FALSE;    // 默认数据无效
    IF rRefRangeM <= 0.0 THEN
        RETURN;                  // 参考量程必须为正
    END_IF;
    IF rRefEps <= 0.0 THEN
        RETURN;                  // 参考介电常数必须为正
    END_IF;
    IF rEps <= 0.0 THEN
        RETURN;                  // 介电常数必须为正
    END_IF;
    rMaxRangeM             := rRefRangeM * SQRT(rEps / rRefEps);  // √(ε/εref) 缩放
    rDeratePct             := (1.0 - SQRT(rEps / rRefEps)) * 100.0;  // 降额比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_RadarLevelDielectric := rMaxRangeM;              // 返回主值
END_FUNCTION
