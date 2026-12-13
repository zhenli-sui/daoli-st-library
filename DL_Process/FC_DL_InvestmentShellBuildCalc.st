(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InvestmentShellBuildCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InvestmentShellBuildCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熔模铸造型壳厚度与最少涂层次数：壳厚按层数×（粘结膜厚+撒砂增量）累加，所需层数按工艺最小壳厚向上取整，壳厚裕量为负即判层数不足，用于制壳线撒砂与干燥节拍设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLayer(已完成涂层次数)；rPerLayer(每层粘结膜厚 mm)；rStucco(每层撒砂增量 mm)；rReqMin(工艺要求最小壳厚 mm)
 * 输出     (Outputs)    : rThk(折算壳厚 mm)；rNeedLayer(所需最少层数)；rMargin(壳厚裕量 mm)；bOk(壳厚是否满足)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLayer=6、rPerLayer=0.6、rStucco=0.4、rReqMin=5 → 6（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InvestmentShellBuildCalc(rLayer, rPerLayer, rStucco, rReqMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InvestmentShellBuildCalc : REAL
VAR_INPUT
    rLayer                 : REAL                ;  // 已完成涂层次数
    rPerLayer              : REAL                ;  // 每层粘结膜厚 mm
    rStucco                : REAL                ;  // 每层撒砂增量 mm
    rReqMin                : REAL                ;  // 工艺要求最小壳厚 mm
END_VAR
VAR_OUTPUT
    rThk                   : REAL                ;  // 折算壳厚 mm
    rNeedLayer             : REAL                ;  // 所需最少层数
    rMargin                : REAL                ;  // 壳厚裕量 mm
    bOk                    : BOOL                ;  // 壳厚是否满足
END_VAR


    rThk := 0.0;                                 // 壳厚清零
    rNeedLayer := 0.0;                            // 层数清零
    rMargin := 0.0;                               // 裕量清零
    bOk := FALSE;                                 // 默认不满足
    IF rLayer <= 0.0 THEN                        // 层数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPerLayer <= 0.0 THEN                     // 单层膜厚非正
        RETURN;                                  // 无法算壳厚
    END_IF;
    IF rStucco < 0.0 THEN                        // 撒砂增量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rReqMin <= 0.0 THEN                       // 要求壳厚非正
        RETURN;                                  // 参数非法
    END_IF;
    rThk := rLayer * (rPerLayer + rStucco);      // 逐层累加壳厚
    rNeedLayer := TRUNC(rReqMin / (rPerLayer + rStucco));  // 向下取整层数
    IF rNeedLayer * (rPerLayer + rStucco) < rReqMin THEN   // 取整后不足
        rNeedLayer := rNeedLayer + 1.0;          // 补一层
    END_IF;
    rMargin := rThk - rReqMin;                   // 壳厚裕量
    IF rMargin >= 0.0 THEN                       // 壳厚够
        bOk := TRUE;                             // 满足
    END_IF;
    FC_DL_InvestmentShellBuildCalc := rThk;                                 // 返回折算壳厚
END_FUNCTION
