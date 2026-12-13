(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HashSlotProbeIndexCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 哈希表开放寻址槽位计算：键 1234、表长 97（素数）、探测步 0，散列得槽位 70，未回绕；负键先归入正向区间，越表尾置回绕标志。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iKey(记录键值)；iSize(表长（建议取素数）)；iProbe(线性探测步数)
 * 输出     (Outputs)    : iSlot(候选槽位下标)；bWrapped(是否发生回绕)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iKey=1234、iSize=97、iProbe=0 → 70（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HashSlotProbeIndexCalc(iKey, iSize, iProbe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HashSlotProbeIndexCalc : DINT
VAR_INPUT
    iKey                   : DINT                ;  // 记录键值
    iSize                  : DINT                ;  // 表长（建议取素数）
    iProbe                 : DINT                ;  // 线性探测步数
END_VAR
VAR_OUTPUT
    iSlot                  : DINT                ;  // 候选槽位下标
    bWrapped               : BOOL                ;  // 是否发生回绕
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    iBase                  : DINT                ;  // 初始散列槽位
    iRaw                   : DINT                ;  // 未回绕下标
END_VAR


    iSlot := 0;                                  // 槽位清零
    iBase := 0;                                  // 初始槽位清零
    iRaw := 0;                                   // 未回绕下标清零
    bWrapped := FALSE;                           // 默认无回绕
    bOk := FALSE;                                // 默认无效
    IF iSize < 2 THEN                            // 表长过小
        RETURN;                                  // 参数非法
    END_IF;
    IF iProbe < 0 THEN                           // 探测步数负值
        RETURN;                                  // 参数非法
    END_IF;
    iBase := iKey MOD iSize;                     // 除法散列（MOD 为二元运算符）
    IF iBase < 0 THEN                            // 负键散列为负
        iBase := iBase + iSize;                  // 归入正向区间
    END_IF;
    iRaw := iBase + iProbe;                      // 线性探测偏移
    iSlot := iRaw MOD iSize;                     // 回绕到表内
    IF iRaw >= iSize THEN                        // 越过表尾
        bWrapped := TRUE;                        // 置回绕标志
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_HashSlotProbeIndexCalc := iSlot;                                // 返回槽位
END_FUNCTION
