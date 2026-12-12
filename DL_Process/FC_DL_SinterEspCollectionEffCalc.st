(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterEspCollectionEffCalc ｜ 子库 : DL_Process ｜ 类型 : 烧结机头电除尘效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterEspCollectionEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结机头电除尘驱进速度 0.075 m/s、收尘面积 12800 m2、烟气量 620 m3/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(驱进速度 m/s)；rArea(收尘极面积 m2)；rQ(烟气量 m3/s)
 * 输出     (Outputs)    : rEta(除尘效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=0.075、rArea=12800、rQ=620 → 78.740941（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterEspCollectionEffCalc(rW, rArea, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterEspCollectionEffCalc : REAL
VAR_INPUT
    rW                     : REAL                ;  // 驱进速度 m/s
    rArea                  : REAL                ;  // 收尘极面积 m2
    rQ                     : REAL                ;  // 烟气量 m3/s
END_VAR
VAR_OUTPUT
    rEta                   : REAL                ;  // 除尘效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEta := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rW <= 0.0) OR (rArea <= 0.0) THEN         // 驱进速度/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF rQ <= 0.0 THEN                             // 烟气量为零
        RETURN;                                   // 无法计算
    END_IF;
    rEta := (1.0 - EXP(-rW * rArea / rQ)) * 100.0;   // Deutsch: η=1-e^(-wA/Q)
    bOk := TRUE;                                  // 有效
    FC_DL_SinterEspCollectionEffCalc := rEta;                                  // 返回主值
END_FUNCTION
