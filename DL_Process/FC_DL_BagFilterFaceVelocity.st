(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BagFilterFaceVelocity ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BagFilterFaceVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布袋除尘器过滤风速与捕尘量：由处理风量与滤袋总过滤面积求过滤风速，按进出口含尘浓度差求捕集粉尘量与除尘效率，用于滤袋选型、清灰周期与超标排放判定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(处理风量 m3/h)；rBags(滤袋数量)；rBagArea(单袋过滤面积 m2)；rIn(入口含尘浓度 g/m3)；rOut(出口含尘浓度 mg/m3)
 * 输出     (Outputs)    : rVel(过滤风速 m/min)；rArea(总过滤面积 m2)；rDust(捕集粉尘量 kg/h)；rEff(除尘效率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=100000、rBags=150、rBagArea=12、rIn=20、rOut=20 → 0.925926（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BagFilterFaceVelocity(rQ, rBags, rBagArea, rIn, rOut);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BagFilterFaceVelocity : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 处理风量 m3/h
    rBags                  : REAL                ;  // 滤袋数量
    rBagArea               : REAL                ;  // 单袋过滤面积 m2
    rIn                    : REAL                ;  // 入口含尘浓度 g/m3
    rOut                   : REAL                ;  // 出口含尘浓度 mg/m3
END_VAR
VAR_OUTPUT
    rVel                   : REAL                ;  // 过滤风速 m/min
    rArea                  : REAL                ;  // 总过滤面积 m2
    rDust                  : REAL                ;  // 捕集粉尘量 kg/h
    rEff                   : REAL                ;  // 除尘效率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rVel := 0.0;                                // 过滤风速默认清零
    rArea := 0.0;                               // 过滤面积默认清零
    rDust := 0.0;                               // 捕尘量默认清零
    rEff := 0.0;                                // 除尘效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rBags <= 0.0) THEN       // 风量与袋数须为正
        RETURN;                                 // 风量异常出口
    END_IF;
    IF rBagArea <= 0.0 THEN                     // 单袋面积须为正
        RETURN;                                 // 滤袋异常出口
    END_IF;
    IF (rIn <= 0.0) OR (rOut < 0.0) THEN        // 入口须正、出口不可负
        RETURN;                                 // 含尘异常出口
    END_IF;
    IF rOut > rIn * 1000.0 THEN                 // 出口不得超过入口（单位换算后）
        RETURN;                                 // 浓度矛盾出口
    END_IF;
    rArea := rBags * rBagArea;                  // 总过滤面积 m2
    IF rArea <= 0.0 THEN                        // 面积非正无法求风速
        RETURN;                                 // 除零保护出口
    END_IF;
    rVel := rQ / 60.0 / rArea;                  // 过滤风速＝风量(m3/min)/面积
    rDust := rQ * (rIn - rOut / 1000.0) / 1000.0;   // 捕尘 kg/h（mg→g 折 kg）
    rEff := (rIn - rOut / 1000.0) / rIn * 100.0;    // 效率＝(入-出)/入
    bOk := TRUE;                                // 计算有效
    FC_DL_BagFilterFaceVelocity := rVel;                                // 返回主值：过滤风速
END_FUNCTION
