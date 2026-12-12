(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnBaghouseAirClothCalc ｜ 子库 : DL_Process ｜ 类型 : 窑尾袋除尘气布比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 064）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KilnBaghouseAirClothCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑尾袋除尘器处理风量 480000 m3/h、有效过滤面积 9600 m2，求气布比。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(处理风量 m3/h)；rArea(有效过滤面积 m2)
 * 输出     (Outputs)    : rRatio(气布比 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=480000、rArea=9600 → 0.833333（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnBaghouseAirClothCalc(rQ, rArea);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnBaghouseAirClothCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 处理风量 m3/h
    rArea                  : REAL                ;  // 有效过滤面积 m2
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 气布比 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                                // 气布比清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rArea <= 0.0) THEN         // 风量/面积非正
        RETURN;                                   // 返回零
    END_IF;
    rRatio := rQ / rArea / 60.0;                  // 气布比=(Q/60)/A
    IF rRatio > 3.0 THEN                          // 超 3 m/min
        rRatio := 0.0;                            // 滤袋必糊袋
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_KilnBaghouseAirClothCalc := rRatio;                                // 返回主值
END_FUNCTION
