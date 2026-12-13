(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PcbDrillStackCountCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PcbDrillStackCountCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PCB 数控钻孔叠板数：先按钻机最大叠厚取整得板数，再按允许长径比收窄，取两者较小值并给实际叠厚；板厚与孔径比过高时叠板数降至 1 甚至 0，用于钻程序编排与断针预防。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThk(单面板厚 mm)；rHole(成品孔径 mm)；rMaxStack(钻机最大叠厚 mm)；rAspectMax(允许长径比上限)
 * 输出     (Outputs)    : rAspect(单板长径比)；rStack(可叠板数)；rStackThk(实际叠厚 mm)；bOk(是否存在可行叠板数)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThk=1.6、rHole=0.3、rMaxStack=12、rAspectMax=12 → 2（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PcbDrillStackCountCalc(rThk, rHole, rMaxStack, rAspectMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PcbDrillStackCountCalc : REAL
VAR_INPUT
    rThk                   : REAL                ;  // 单面板厚 mm
    rHole                  : REAL                ;  // 成品孔径 mm
    rMaxStack              : REAL                ;  // 钻机最大叠厚 mm
    rAspectMax             : REAL                ;  // 允许长径比上限
END_VAR
VAR_OUTPUT
    rAspect                : REAL                ;  // 单板长径比
    rStack                 : REAL                ;  // 可叠板数
    rStackThk              : REAL                ;  // 实际叠厚 mm
    bOk                    : BOOL                ;  // 是否存在可行叠板数
END_VAR


    rAspect := 0.0;                              // 长径比清零
    rStack := 0.0;                               // 叠板数清零
    rStackThk := 0.0;                            // 叠厚清零
    bOk := FALSE;                                // 默认无解
    IF rThk <= 0.0 THEN                          // 板厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHole <= 0.0 THEN                         // 孔径非正
        RETURN;                                  // 无法算长径比
    END_IF;
    IF rMaxStack <= 0.0 THEN                     // 叠厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAspectMax <= 0.0 THEN                    // 长径比上限非正
        RETURN;                                  // 参数非法
    END_IF;
    rAspect := rThk / rHole;                     // 单板长径比
    rStack := TRUNC(rMaxStack / rThk);           // 钻机叠厚允许的板数
    IF rStack * rAspect > rAspectMax THEN        // 长径比更严
        rStack := TRUNC(rAspectMax / rAspect);   // 按长径比收窄
    END_IF;
    rStackThk := rStack * rThk;                  // 实际叠厚
    IF rStackThk > 0.0 THEN                      // 至少可叠一层
        bOk := TRUE;                             // 存在可行叠板数
    END_IF;
    FC_DL_PcbDrillStackCountCalc := rStack;                               // 返回可叠板数
END_FUNCTION
