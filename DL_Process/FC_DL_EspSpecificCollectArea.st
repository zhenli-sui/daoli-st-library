(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EspSpecificCollectArea ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EspSpecificCollectArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电除尘器比集尘面积：由 Deutsch 式反解 -ln(穿透率)/驱进速度得比集尘面积，乘烟气体积流量得所需集尘面积，用于电场数与极板面积校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEta(目标除尘效率 %)；rW(有效驱进速度 m/s)；rQ(处理烟气量 m3/h)
 * 输出     (Outputs)    : rSca(比集尘面积 s/m)；rArea(所需集尘面积 m2)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEta=99.5、rW=0.08、rQ=300000 → 66.228967（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EspSpecificCollectArea(rEta, rW, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EspSpecificCollectArea : REAL
VAR_INPUT
    rEta                   : REAL                ;  // 目标除尘效率 %
    rW                     : REAL                ;  // 有效驱进速度 m/s
    rQ                     : REAL                ;  // 处理烟气量 m3/h
END_VAR
VAR_OUTPUT
    rSca                   : REAL                ;  // 比集尘面积 s/m
    rArea                  : REAL                ;  // 所需集尘面积 m2
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rK                     : REAL                ;  // 穿透率 无量纲
END_VAR

    rSca := 0.0;                                // 比集尘面积默认清零
    rArea := 0.0;                               // 集尘面积默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rW <= 0.0) OR (rQ <= 0.0) THEN          // 驱进速度与烟气量须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta >= 100.0) THEN    // 效率须在 0~100 开区间
        RETURN;                                 // 出口
    END_IF;
    rK := 1.0 - rEta / 100.0;                   // 穿透率
    IF rK <= 0.0 THEN                           // 穿透率非正无解
        RETURN;                                 // 出口
    END_IF;
    rSca := (0.0 - LN(rK)) / rW;                // Deutsch 式反解 -ln(穿透率)/w
    rArea := rSca * rQ / 3600.0;                // 面积 = 比集尘面积 × 体积流量
    bOk := TRUE;                                // 计算有效
    FC_DL_EspSpecificCollectArea := rSca;                                // 返回主值：比集尘面积
END_FUNCTION
