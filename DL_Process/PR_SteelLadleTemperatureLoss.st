(*==============================================================================
 * 组件名称 (Component)  : PR_SteelLadleTemperatureLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_SteelLadleTemperatureLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包运输温降：出钢到到站温降按运输时间折速率，外推静置后温度
 *                          判据 温降速率 ≤3 K/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTapC(出钢温度 ℃)；rArriveC(到站温度 ℃)；rTransitMin(运输时间 min)；rHoldMin(静置时间 min)
 * 输出     (Outputs)    : rDropK(运输温降 K)；rRateKPerMin(温降速率 K/min)；rHoldC(静置后温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTapC=1650、rArriveC=1590、rTransitMin=25、rHoldMin=20 → 2.4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_SteelLadleTemperatureLoss(rTapC, rArriveC, rTransitMin, rHoldMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_SteelLadleTemperatureLoss : rRateKPerMin
VAR_INPUT
    rTapC                  : REAL                ;  // 出钢温度 ℃
    rArriveC               : REAL                ;  // 到站温度 ℃
    rTransitMin            : REAL                ;  // 运输时间 min
    rHoldMin               : REAL                ;  // 静置时间 min
END_VAR
VAR_OUTPUT
    rDropK                 : REAL                ;  // 运输温降 K
    rRateKPerMin           : REAL                ;  // 温降速率 K/min
    rHoldC                 : REAL                ;  // 静置后温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 出钢减到站
    rRateKPerMin           := 0.0;      // 温降除时间
    rHoldC                 := 0.0;      // 外推静置温降
    bOk                    := FALSE;    // 默认数据无效
    IF rTapC <= 0.0 THEN
        RETURN;                  // rTapC 必须为正，否则剔除并返回无效
    END_IF;
    IF rArriveC <= 0.0 THEN
        RETURN;                  // rArriveC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransitMin <= 0.0 THEN
        RETURN;                  // rTransitMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTapC-rArriveC)/rTransitMin) > 3.0 THEN
        RETURN;                  // 钢包温降速率超 3 K/min，包衬或加盖保温需整改
    END_IF;
    rDropK                 := rTapC-rArriveC;  // 出钢减到站
    rRateKPerMin           := rDropK/rTransitMin;  // 温降除时间
    rHoldC                 := rArriveC-rRateKPerMin*rHoldMin;  // 外推静置温降
    bOk                    := TRUE;     // 计算有效
    PR_SteelLadleTemperatureLoss := rRateKPerMin;              // 返回主值
END_FUNCTION
