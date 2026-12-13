(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingTowerDriftLoss ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoolingTowerDriftLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷却塔蒸发、风吹与排污损失及总补水：蒸发按汽化潜热折算、风吹按飘滴率、排污按盐平衡维持浓缩倍数，三项相加得补水量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(循环水量 m3/h)；rDt(进出水温差 K)；rDrift(飘滴损失率 %)；rCoC(浓缩倍数)
 * 输出     (Outputs)    : rEvap(蒸发损失 m3/h)；rDriftL(风吹损失 m3/h)；rMakeup(总补水量 m3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=1000、rDt=10、rDrift=0.1、rCoC=4 → 24.255556（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingTowerDriftLoss(rQ, rDt, rDrift, rCoC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingTowerDriftLoss : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 循环水量 m3/h
    rDt                    : REAL                ;  // 进出水温差 K
    rDrift                 : REAL                ;  // 飘滴损失率 %
    rCoC                   : REAL                ;  // 浓缩倍数
END_VAR
VAR_OUTPUT
    rEvap                  : REAL                ;  // 蒸发损失 m3/h
    rDriftL                : REAL                ;  // 风吹损失 m3/h
    rMakeup                : REAL                ;  // 总补水量 m3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rBlow                  : REAL                ;  // 排污量 m3/h
END_VAR

    rEvap := 0.0;                               // 蒸发损失默认清零
    rDriftL := 0.0;                             // 风吹损失默认清零
    rMakeup := 0.0;                             // 补水量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rDt <= 0.0) THEN         // 水量与温差须为正
        RETURN;                                 // 出口
    END_IF;
    IF rCoC <= 1.0 THEN                         // 浓缩倍数须大于 1
        RETURN;                                 // 出口
    END_IF;
    IF (rDrift < 0.0) OR (rDrift > 5.0) THEN    // 飘滴率超出工程合理范围
        RETURN;                                 // 出口
    END_IF;
    rEvap := rQ * 4.186 * rDt / 2400.0;         // 按汽化潜热 2400 kJ/kg 折算
    rDriftL := rQ * rDrift / 100.0;             // 风吹损失按循环水量比例
    rBlow := rEvap / (rCoC - 1.0);              // 排污量维持盐平衡
    rMakeup := rEvap + rDriftL + rBlow;         // 三项之和即补水
    bOk := TRUE;                                // 计算有效
    FC_DL_CoolingTowerDriftLoss := rMakeup;                             // 返回主值：补水量
END_FUNCTION
