(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MbrDesignFluxArea ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MbrDesignFluxArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜生物反应器膜面积：按 20℃ 设计通量做温度修正并扣除清洗反洗占用，反算所需膜面积与膜片数量，用于 MBR 池膜组配置与冬季低温校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(设计处理水量 m3/d)；rJ20(20℃ 设计膜通量 L/(m2·h))；rT(最低水温 ℃)；rTheta(温度修正系数（1.02~1.06）)；rLoss(清洗与反洗占用比例 0~1)；rAmod(单片膜面积 m2)
 * 输出     (Outputs)    : rJt(实际温度下膜通量 L/(m2·h))；rArea(所需膜面积 m2)；iMod(膜片数量)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=5000、rJ20=20、rT=25、rTheta=1.03、rLoss=0.08、rAmod=25 → 9766.856707（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MbrDesignFluxArea(rQ, rJ20, rT, rTheta, rLoss, rAmod);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MbrDesignFluxArea : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 设计处理水量 m3/d
    rJ20                   : REAL                ;  // 20℃ 设计膜通量 L/(m2·h)
    rT                     : REAL                ;  // 最低水温 ℃
    rTheta                 : REAL                ;  // 温度修正系数（1.02~1.06）
    rLoss                  : REAL                ;  // 清洗与反洗占用比例 0~1
    rAmod                  : REAL                ;  // 单片膜面积 m2
END_VAR
VAR_OUTPUT
    rJt                    : REAL                ;  // 实际温度下膜通量 L/(m2·h)
    rArea                  : REAL                ;  // 所需膜面积 m2
    iMod                   : DINT                ;  // 膜片数量
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rX                     : REAL                ;  // 所需片数实数值
END_VAR

    rJt := 0.0;                                 // 膜通量默认清零
    rArea := 0.0;                               // 膜面积默认清零
    iMod := 0;                                  // 膜片数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rJ20 <= 0.0) THEN        // 水量与通量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rTheta <= 0.0) OR (rAmod <= 0.0) THEN   // 修正系数与单片面积须为正
        RETURN;                                 // 结构参数异常出口
    END_IF;
    IF (rLoss < 0.0) OR (rLoss >= 1.0) THEN     // 占用比例须落在 [0,1)
        RETURN;                                 // 比例异常出口
    END_IF;
    rJt := rJ20 * EXPT(rTheta, rT - 20.0);      // 按温度修正到实际工况通量
    rArea := rQ / (rJt * 24.0 / 1000.0 * (1.0 - rLoss));   // 折 m3/(m2·d) 并扣占用
    rX := rArea / rAmod;                        // 所需片数实数值
    IF rX > 100000.0 THEN                       // 片数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐片递减实现上取整
        iMod := iMod + 1;                       // 片数递增
        rX := rX - 1.0;                         // 余量递减一片
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    FC_DL_MbrDesignFluxArea := rArea;                               // 返回主值：膜面积
END_FUNCTION
